import { readFile } from "node:fs/promises";
import { createHash } from "node:crypto";
import { test, before, after } from "node:test";
import assert from "node:assert/strict";
import { initializeTestEnvironment, assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { initializeApp, deleteApp } from "firebase/app";
import { getAuth, connectAuthEmulator, createUserWithEmailAndPassword } from "firebase/auth";
import { getFunctions, connectFunctionsEmulator, httpsCallable } from "firebase/functions";
import { doc, getDoc, getDocFromServer, getDocs, setDoc, collection, query, where } from "firebase/firestore";

const projectId = "demo-rudolstadt", edition = "rudolstadt-2026", second = "other-festival-2027";
const all = { savedEvents: true, ratings: true, notes: false }, none = { savedEvents: false, ratings: false, notes: false };
const payload = id => ({ savedEventIDs: [id], artistPreferences: [{ artistID: id, rating: 3 }], artistNotes: ["PRIVATE"], email: "PRIVATE" });
const apps = []; let env, alice, bob, carol;
async function account(name) {
  const app = initializeApp({ projectId, apiKey: "demo-api-key", appId: `global-${name}` }, `global-${name}`); apps.push(app);
  const auth = getAuth(app); connectAuthEmulator(auth, "http://127.0.0.1:9099", { disableWarnings: true });
  const { user } = await createUserWithEmailAndPassword(auth, `global-${name}@example.org`, "emulator-only-password");
  const functions = getFunctions(app, "europe-west3"); connectFunctionsEmulator(functions, "127.0.0.1", 5001);
  const d = { uid: user.uid, call: async (name, data = {}) => (await httpsCallable(functions, name)({ protocol: 2, owner: user.uid, ...data })).data };
  await d.call("setFriendIdentity", { identity: { name, hue: 30 } });
  return d;
}
const category = (owner, kind, year = edition) => `friendProfileEditions/${year}/profiles/${owner}/categories/${kind}`;
const edge = (owner, other) => `friendships/${owner}/friends/${other}`;
before(async () => {
  env = await initializeTestEnvironment({ projectId, firestore: { host: "127.0.0.1", port: 8080, rules: await readFile(new URL("../../firestore.rules", import.meta.url), "utf8") } });
  await env.clearFirestore();
  [alice, bob, carol] = await Promise.all([account("alice"), account("bob"), account("carol")]);
});
after(async () => { await env?.cleanup(); await Promise.all(apps.map(deleteApp)); });

test("one friendship shares concerts and ratings across festivals until removal", { timeout: 60_000 }, async () => {
  const aliceDB = env.authenticatedContext(alice.uid).firestore(), bobDB = env.authenticatedContext(bob.uid).firestore(), carolDB = env.authenticatedContext(carol.uid).firestore();
  for (const year of [edition, second]) {
    await alice.call("publishFriendProfile", { edition: year, profile: payload(year === edition ? 42 : 77) });
    await bob.call("publishFriendProfile", { edition: year, profile: payload(99) });
  }
  await assertFails(getDoc(doc(bobDB, category(alice.uid, "savedEvents"))));
  const invite = await alice.call("createFriendInvite", { sharing: all });
  assert.deepEqual(await bob.call("previewFriendInvite", { token: invite.token }), { name: "alice", sharing: all });
  await bob.call("acceptFriendInvite", { token: invite.token, sharing: all });
  for (const year of [edition, second]) {
    for (const kind of ["savedEvents", "ratings"]) {
      await assertSucceeds(getDoc(doc(bobDB, category(alice.uid, kind, year))));
      await assertSucceeds(getDoc(doc(aliceDB, category(bob.uid, kind, year))));
      await assertFails(getDoc(doc(carolDB, category(alice.uid, kind, year))));
    }
  }
  await assertFails(getDocs(collection(bobDB, "friendIdentities")));
  await assertFails(getDocs(collection(bobDB, `friendProfileEditions/${edition}/profiles/${alice.uid}/categories`)));
  await assertFails(setDoc(doc(aliceDB, edge(alice.uid, bob.uid)), { sharing: all }));
  await assertFails(getDocs(collection(bobDB, `friendships/${alice.uid}/friends`)));
  assert.deepEqual(Object.keys((await getDoc(doc(bobDB, category(alice.uid, "savedEvents")))).data()), ["savedEventIDs"]);
  await alice.call("removeFriend", { uid: bob.uid });
  for (const year of [edition, second]) await assertFails(getDocFromServer(doc(bobDB, category(alice.uid, "savedEvents", year))));
  await assertFails(getDocFromServer(doc(bobDB, `friendIdentities/${alice.uid}`)));
  assert.equal((await getDocFromServer(doc(aliceDB, edge(alice.uid, bob.uid)))).exists(), false);
});

test("friendships do not require an existing festival profile", async () => {
  const owner = await account("default-owner"), friend = await account("default-friend");
  const invite = await owner.call("createFriendInvite", { sharing: all });
  await friend.call("acceptFriendInvite", { token: invite.token, sharing: all });
  const friendDB = env.authenticatedContext(friend.uid).firestore();
  assert.equal((await getDoc(doc(friendDB, `friendIdentities/${owner.uid}`))).exists(), true);
  await owner.call("publishFriendProfile", { edition: "future-festival-2028", profile: payload(100) });
  for (const kind of ["savedEvents", "ratings"]) await assertSucceeds(getDocFromServer(doc(friendDB, category(owner.uid, kind, "future-festival-2028"))));
});

test("one-time consumption is atomic and existing legacy restrictions are preserved", async () => {
  const owner = await account("race-owner"), a = await account("race-a"), b = await account("race-b");
  const invite = await owner.call("createFriendInvite", { sharing: all });
  const result = await Promise.allSettled([a.call("acceptFriendInvite", { token: invite.token, sharing: all }), b.call("acceptFriendInvite", { token: invite.token, sharing: all })]);
  assert.equal(result.filter(x => x.status === "fulfilled").length, 1);
  const winner = result[0].status === "fulfilled" ? a : b;
  await env.withSecurityRulesDisabled(async ctx => {
    await setDoc(doc(ctx.firestore(), edge(owner.uid, winner.uid)), { sharing: none }, { merge: true });
    await setDoc(doc(ctx.firestore(), edge(winner.uid, owner.uid)), { receiving: none }, { merge: true });
    await setDoc(doc(ctx.firestore(), `friendships/${owner.uid}`), { lastInviteAt: new Date(0) }, { merge: true });
  });
  const repeated = await owner.call("createFriendInvite", { sharing: all });
  await winner.call("acceptFriendInvite", { token: repeated.token, sharing: all });
  const connection = (await getDoc(doc(env.authenticatedContext(owner.uid).firestore(), edge(owner.uid, winner.uid)))).data();
  assert.deepEqual(connection.sharing, none);
  assert.deepEqual(connection.receiving, all);
});

test("legacy friendships and invitations grant no global access; malformed and expired invites fail", async () => {
  const token = "z".repeat(43), id = createHash("sha256").update(token).digest("hex");
  await env.withSecurityRulesDisabled(async ctx => {
    await setDoc(doc(ctx.firestore(), `friendEditions/${edition}/members/${alice.uid}/friends/${carol.uid}`), { uid: carol.uid });
    await setDoc(doc(ctx.firestore(), `friendEditions/${edition}/profiles/${carol.uid}`), { ...payload(42), name: "Old friend" });
    await setDoc(doc(ctx.firestore(), `friendInvites/${id}`), { owner: alice.uid, edition, expiresAt: new Date(Date.now() + 86400_000) });
  });
  const db = env.authenticatedContext(alice.uid).firestore();
  await assertFails(getDoc(doc(db, `friendEditions/${edition}/profiles/${carol.uid}`)));
  await assertFails(getDoc(doc(db, `friendIdentities/${carol.uid}`)));
  await assert.rejects(carol.call("acceptFriendInvite", { token, sharing: all }));
  await env.withSecurityRulesDisabled(async ctx => { await setDoc(doc(ctx.firestore(), `friendInvitesV2/${id}`), { version: 2, owner: alice.uid, sharing: all, expiresAt: new Date(0) }); });
  await assert.rejects(carol.call("acceptFriendInvite", { token, sharing: all }));
  await assert.rejects(alice.call("acceptFriendInvite", { token, sharing: all }));
  await assert.rejects(alice.call("createFriendInvite", { sharing: { savedEvents: "yes", ratings: true } }));
  await assert.rejects(alice.call("publishFriendProfile", { protocol: 1, edition, profile: payload(42) }), e => e.code === "functions/failed-precondition");
});


test("notes and their history remain private even with legacy note grants", { timeout: 60_000 }, async () => {
  const owner = await account("notes-owner"), friend = await account("notes-friend");
  for (const year of [edition, second]) await owner.call("syncOwnProfile", { edition: year, records: [
    { key: "note:7", version: { modifiedAt: 10, changeID: "note-first" }, value: { kind: "note", id: 7, noteText: "PRIVATE NOTE" } },
  ] });
  const invite = await owner.call("createFriendInvite", { sharing: all });
  await friend.call("acceptFriendInvite", { token: invite.token, sharing: all });
  await env.withSecurityRulesDisabled(async ctx => {
    await setDoc(doc(ctx.firestore(), edge(owner.uid, friend.uid)), { sharing: { ...all, notes: true } }, { merge: true });
  });
  const db = env.authenticatedContext(friend.uid).firestore(), ownDB = env.authenticatedContext(owner.uid).firestore();
  for (const year of [edition, second]) {
    const path = `users/${owner.uid}/profileEditions/${year}`;
    await assertFails(getDoc(doc(db, `${path}/records/note:7`)));
    await assertFails(getDocs(query(collection(db, `${path}/records`), where("value.kind", "==", "note"))));
    await assertFails(getDocs(collection(db, `${path}/noteVersions`)));
    await assertSucceeds(getDoc(doc(ownDB, `${path}/records/note:7`)));
    assert.equal((await getDocs(collection(ownDB, `${path}/noteVersions`))).size, 1);
  }
  await assert.rejects(owner.call("createFriendInvite", { sharing: { ...all, notes: true } }));
});
