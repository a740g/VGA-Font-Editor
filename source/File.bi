'-----------------------------------------------------------------------------------------------------------------------
' File management routines
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

''' @brief Loads a file from disk or from a URL into memory.
''' @param PathOrURL The local file path or URL to load.
''' @return The loaded file content as a string, or empty string on failure.
DECLARE FUNCTION File_Load (PathOrURL AS STRING) AS STRING

''' @brief Loads a whole file from disk into memory.
''' @param path The local file path to load.
''' @return The loaded file content as a string, or empty string if file does not exist.
DECLARE FUNCTION File_LoadFromDisk (path AS STRING) AS STRING

''' @brief Loads a whole file from an HTTP URL into memory.
''' @param url The URL to download from.
''' @return The downloaded content as a string, or empty string on failure.
DECLARE FUNCTION File_LoadFromURL (url AS STRING) AS STRING

''' @brief Configures properties for the HTTP file downloader.
''' @param updatesPerSecond The maximum number of download loop cycles per second (refresh rate).
''' @param timeoutSeconds The timeout in seconds before download aborts.
DECLARE SUB File_SetDownloaderProperties (updatesPerSecond AS _UNSIGNED LONG, timeoutSeconds AS _UNSIGNED LONG)

''' @brief Saves a buffer to a file on disk.
''' @param buffer The string buffer to save.
''' @param fileName The path of the file to save to.
''' @param overwrite If _FALSE and the file already exists, the file will not be overwritten.
''' @return _TRUE if the file was written, _FALSE if skipped due to existing file.
DECLARE FUNCTION File_Save (buffer AS STRING, fileName AS STRING, overwrite AS _BYTE) AS _BYTE

''' @brief Copies a source file to a destination file.
''' @param fileSrc The path of the source file.
''' @param fileDst The path of the destination file.
''' @param overwrite If _FALSE and the destination file already exists, it will not be overwritten.
''' @return _TRUE if the copy succeeded, _FALSE otherwise.
DECLARE FUNCTION File_Copy (fileSrc AS STRING, fileDst AS STRING, overwrite AS _BYTE) AS _BYTE
