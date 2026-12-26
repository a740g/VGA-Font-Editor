'-----------------------------------------------------------------------------------------------------------------------
' 2D single-precision floating point bounding box routines
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'Vector2f.bi'

TYPE Bounds2f
    lt AS Vector2f ' Left-Top
    rb AS Vector2f ' Right-Bottom
END TYPE

''' @brief Initializes a bounding box with coordinates.
''' @param x1 The left coordinate.
''' @param y1 The top coordinate.
''' @param x2 The right coordinate.
''' @param y2 The bottom coordinate.
''' @param dst Destination Bounds2f object.
DECLARE SUB Bounds2f_Initialize (x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE, dst AS Bounds2f)

''' @brief Initializes a bounding box with two Vector2f points.
''' @param lt Left-top point.
''' @param rb Right-bottom point.
''' @param dst Destination Bounds2f object.
DECLARE SUB Bounds2f_InitializeWithVectors (lt AS Vector2f, rb AS Vector2f, dst AS Bounds2f)

''' @brief Sets coordinates of a bounding box (alias of Bounds2f_Initialize).
''' @param x1 The left coordinate.
''' @param y1 The top coordinate.
''' @param x2 The right coordinate.
''' @param y2 The bottom coordinate.
''' @param dst Destination Bounds2f object.
DECLARE SUB Bounds2f_Set (x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE, dst AS Bounds2f)

''' @brief Sanitizes a bounding box ensuring lt.x <= rb.x and lt.y <= rb.y.
''' @param b The bounding box to sanitize in-place.
DECLARE SUB Bounds2f_Sanitize (b AS Bounds2f)

''' @brief Returns the width of a sanitized bounding box.
''' @param b The bounding box.
''' @return The width (rb.x - lt.x).
DECLARE FUNCTION Bounds2f_GetWidth (b AS Bounds2f) AS SINGLE

''' @brief Returns the height of a sanitized bounding box.
''' @param b The bounding box.
''' @return The height (rb.y - lt.y).
DECLARE FUNCTION Bounds2f_GetHeight (b AS Bounds2f) AS SINGLE

''' @brief Returns the discrete / inclusive width of a sanitized bounding box including both edges (1 + rb.x - lt.x).
''' @param b The bounding box.
''' @return The inclusive width (1 + rb.x - lt.x).
DECLARE FUNCTION Bounds2f_GetDiscreteWidth (b AS Bounds2f) AS SINGLE

''' @brief Returns the discrete / inclusive height of a sanitized bounding box including both edges (1 + rb.y - lt.y).
''' @param b The bounding box.
''' @return The inclusive height (1 + rb.y - lt.y).
DECLARE FUNCTION Bounds2f_GetDiscreteHeight (b AS Bounds2f) AS SINGLE

''' @brief Tests if a point lies within a bounding box (assumes sanitized).
''' @param b The bounding box.
''' @param pt The point to test.
''' @return True if the point is inside or on the boundaries of the bounding box.
DECLARE FUNCTION Bounds2f_ContainsPoint (b AS Bounds2f, pt AS Vector2f) AS _BYTE

''' @brief Tests if coordinate (x, y) lies within a bounding box (assumes sanitized).
''' @param b The bounding box.
''' @param x The x-coordinate.
''' @param y The y-coordinate.
''' @return True if the point is inside or on the boundaries of the bounding box.
DECLARE FUNCTION Bounds2f_ContainsPointXY (b AS Bounds2f, x AS SINGLE, y AS SINGLE) AS _BYTE

''' @brief Tests if two bounding boxes intersect (assumes sanitized).
''' @param a First bounding box.
''' @param b Second bounding box.
''' @return True if the two bounding boxes overlap.
DECLARE FUNCTION Bounds2f_Intersects (a AS Bounds2f, b AS Bounds2f) AS _BYTE
