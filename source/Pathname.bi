'-----------------------------------------------------------------------------------------------------------------------
' Pathname utility library
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

CONST PATHNAME_DIR_SEPARATOR_CODE_WIN~%% = _ASC_BACKSLASH
CONST PATHNAME_DIR_SEPARATOR_CODE_NIX~%% = _ASC_FORWARDSLASH
CONST PATHNAME_DIR_SEPARATOR_WIN = _CHR_BACKSLASH
CONST PATHNAME_DIR_SEPARATOR_NIX = _CHR_FORWARDSLASH

$IF WINDOWS THEN
    CONST PATHNAME_DIR_SEPARATOR_CODE~%% = PATHNAME_DIR_SEPARATOR_CODE_WIN
    CONST PATHNAME_DIR_SEPARATOR = PATHNAME_DIR_SEPARATOR_WIN
$ELSE
    CONST PATHNAME_DIR_SEPARATOR_CODE~%% = PATHNAME_DIR_SEPARATOR_CODE_NIX
    CONST PATHNAME_DIR_SEPARATOR = PATHNAME_DIR_SEPARATOR_NIX
$END IF

CONST PATHNAME_DIR_CURRENT = _CHR_FULLSTOP + PATHNAME_DIR_SEPARATOR
CONST PATHNAME_DIR_PARENT = _CHR_FULLSTOP + _CHR_FULLSTOP + PATHNAME_DIR_SEPARATOR
CONST PATHNAME_EXT_SEPARATOR_CODE~%% = _ASC_FULLSTOP
CONST PATHNAME_EXT_SEPARATOR = _CHR_FULLSTOP
CONST PATHNAME_SCHEME_TERMINATOR_CODE~%% = _ASC_COLON
CONST PATHNAME_SCHEME_TERMINATOR = _CHR_COLON

''' @brief Recursively builds a list of files matching a delimited set of extensions.
''' @param rootDir Root directory to scan.
''' @param extensions A '|' delimited list of file extensions (e.g. "*.mod|*.s3m|*.xm", ".txt|.doc", or empty / "*.*" for all files). Matching is case-sensitive.
''' @param fileList() Dynamic string array that receives the matching file paths. The caller's lower bound is preserved.
''' @return Number of matching files found.
DECLARE FUNCTION Pathname_BuildFileList (rootDir AS STRING, extensions AS STRING, fileList() AS STRING) AS _UNSIGNED LONG

''' @brief Checks if a path is absolute.
''' @param pathName The path to check.
''' @return _TRUE if the path is absolute, _FALSE otherwise.
DECLARE FUNCTION Pathname_IsAbsolute (pathName AS STRING) AS _BYTE

''' @brief Adds a directory separator to the end of the path if needed.
''' @param pathName The path to fix.
''' @return The fixed path.
DECLARE FUNCTION Pathname_AddDirectorySeparator (pathName AS STRING) AS STRING

''' @brief Fixes the provided filename and path to use the correct path separator.
''' @param pathName The path to fix.
''' @return The fixed path.
DECLARE FUNCTION Pathname_FixDirectorySeparators (pathName AS STRING) AS STRING

''' @brief Returns the filename portion from a file path or URL.
''' @param pathOrURL The path or URL to get the filename from.
''' @return The filename portion of the path or URL.
DECLARE FUNCTION Pathname_GetFileName (pathOrURL AS STRING) AS STRING

''' @brief Returns the path portion from a file path or URL.
''' @param pathOrURL The path or URL to get the path from.
''' @return The path portion of the path or URL.
DECLARE FUNCTION Pathname_GetPath (pathOrURL AS STRING) AS STRING

''' @brief Checks if a path or URL has a file extension.
''' @param pathOrURL The path or URL to check.
''' @return _TRUE if the path or URL has a file extension, _FALSE otherwise.
DECLARE FUNCTION Pathname_HasFileExtension (pathOrURL AS STRING) AS _BYTE

''' @brief Gets the file extension from a path or URL.
''' @param pathOrURL The path or URL to get the file extension from.
''' @return The file extension of the path or URL.
DECLARE FUNCTION Pathname_GetFileExtension (pathOrURL AS STRING) AS STRING

''' @brief Removes the file extension from a path or URL.
''' @param pathOrURL The path or URL to remove the file extension from.
''' @return The path or URL with the file extension removed.
DECLARE FUNCTION Pathname_RemoveFileExtension (pathOrURL AS STRING) AS STRING

''' @brief Returns the drive or scheme portion of a path or URL.
''' @param pathOrURL The path or URL to get the drive or scheme from.
''' @return The drive or scheme portion of the path or URL.
DECLARE FUNCTION Pathname_GetDriveOrScheme (pathOrURL AS STRING) AS STRING

''' @brief Makes a pathname legal by replacing illegal characters with an underscore.
''' @param fileName The pathname to sanitize.
''' @return The sanitized pathname.
DECLARE FUNCTION Pathname_Sanitize (fileName AS STRING) AS STRING
