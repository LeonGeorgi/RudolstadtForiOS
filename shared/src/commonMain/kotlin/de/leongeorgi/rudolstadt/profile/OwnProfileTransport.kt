package de.leongeorgi.rudolstadt.profile

/** Native SDK, durable local storage and local-data import boundaries. */
interface OwnProfileTransport : AccountTransport {
    fun signOutDeletedAccount(owner: String, completed: (FriendsTransportError?) -> Unit) {
        completed(null)
    }

    fun loadLocal(completed: (String?, FriendsTransportError?) -> Unit)

    fun saveLocal(journal: String, completed: (FriendsTransportError?) -> Unit)

    fun observeRecords(
        edition: String,
        owner: String,
        changed: (String?, Boolean, FriendsTransportError?) -> Unit,
    ): FriendsSubscription
}
