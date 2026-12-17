package de.leongeorgi.rudolstadt.android

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.Toast
import androidx.compose.foundation.clickable
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.OpenInNew
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import de.leongeorgi.rudolstadt.android.data.text
import de.leongeorgi.rudolstadt.festival.ProgramLink

@Composable
internal fun WebLink(link: ProgramLink) {
    val context = LocalContext.current
    ListItem(
        headlineContent = { Text(link.titles.text(language).replaceFirstChar { it.titlecase() }) },
        trailingContent = { Icon(Icons.AutoMirrored.Filled.OpenInNew, null) },
        modifier = Modifier.clickable { openURL(context, link.destination) },
    )
}

internal fun openURL(context: Context, value: String) {
    try {
        val action =
            if (value.startsWith("mailto:", ignoreCase = true)) Intent.ACTION_SENDTO
            else Intent.ACTION_VIEW
        context.startActivity(Intent(action, Uri.parse(value)))
    } catch (_: android.content.ActivityNotFoundException) {
        Toast.makeText(context, R.string.open_error, Toast.LENGTH_LONG).show()
    }
}

internal fun share(context: Context, text: String) {
    context.startActivity(
        Intent.createChooser(
            Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text),
            context.getString(R.string.share),
        )
    )
}
