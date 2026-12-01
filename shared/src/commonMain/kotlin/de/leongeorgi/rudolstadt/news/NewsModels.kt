package de.leongeorgi.rudolstadt.news

data class NewsMessage(
    val newsID: Long,
    val languageCode: String,
    val dateAsString: String,
    val timeAsString: String,
    val shortDescription: String,
    val longDescription: String,
    val content: String,
)
