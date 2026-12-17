package de.leongeorgi.rudolstadt.festival

object TextFormatting {
    private val hexadecimalReference = Regex("&#x([0-9A-Fa-f]+);")
    private val decimalReference = Regex("&#([0-9]+);")
    private val lineBreak = Regex(" ?<br> ?")

    fun formatText(value: String): String =
        lineBreak.replace(value, "\n").let { text ->
            var result = text
            for (code in 34..45) result = result.replace("&#$code;", code.toChar().toString())
            result.replace("&nbsp;", " ").replace("&amp;", "&").trim()
        }

    fun decodeCharacterReferences(value: String): String {
        if ("&#" !in value) return value
        fun scalar(code: Int): String? =
            when {
                code !in 0..0x10ffff || code in 0xd800..0xdfff -> null
                code < 0x10000 -> code.toChar().toString()
                else ->
                    "${((code - 0x10000) / 1024 + 0xd800).toChar()}${((code - 0x10000) % 1024 + 0xdc00).toChar()}"
            }
        var result = value
        for ((pattern, radix) in
            listOf(hexadecimalReference to 16, decimalReference to 10)) result =
            pattern.replace(result) { match ->
                match.groupValues[1].toIntOrNull(radix)?.let(::scalar) ?: match.value
            }
        return result
    }
}
