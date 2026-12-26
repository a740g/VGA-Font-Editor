'-----------------------------------------------------------------------------------------------------------------------
' 2D single-precision floating point vector routines
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

TYPE Vector2f
    x AS SINGLE
    y AS SINGLE
END TYPE

''' @brief Initializes a 2D vector with x and y coordinates.
''' @param x The x-coordinate.
''' @param y The y-coordinate.
''' @param dst The destination Vector2f object.
DECLARE SUB Vector2f_Initialize (x AS SINGLE, y AS SINGLE, dst AS Vector2f)

''' @brief Sets the components of a 2D vector (alias of Vector2f_Initialize).
''' @param x The x-coordinate.
''' @param y The y-coordinate.
''' @param dst The destination Vector2f object.
DECLARE SUB Vector2f_Set (x AS SINGLE, y AS SINGLE, dst AS Vector2f)

''' @brief Adds an (x, y) offset to a vector.
''' @param src The source vector.
''' @param x The x offset to add.
''' @param y The y offset to add.
''' @param dst The destination vector.
DECLARE SUB Vector2f_AddXY (src AS Vector2f, x AS SINGLE, y AS SINGLE, dst AS Vector2f)

''' @brief Adds two vectors: dst = a + b.
''' @param a First vector.
''' @param b Second vector.
''' @param dst Destination vector.
DECLARE SUB Vector2f_Add (a AS Vector2f, b AS Vector2f, dst AS Vector2f)

''' @brief Subtracts vector b from vector a: dst = a - b.
''' @param a First vector.
''' @param b Second vector.
''' @param dst Destination vector.
DECLARE SUB Vector2f_Subtract (a AS Vector2f, b AS Vector2f, dst AS Vector2f)

''' @brief Multiplies two vectors component-wise: dst = a * b.
''' @param a First vector.
''' @param b Second vector.
''' @param dst Destination vector.
DECLARE SUB Vector2f_Multiply (a AS Vector2f, b AS Vector2f, dst AS Vector2f)

''' @brief Scales a vector by a scalar factor: dst = src * scalar.
''' @param src Source vector.
''' @param scalar Scaling multiplier.
''' @param dst Destination vector.
DECLARE SUB Vector2f_Scale (src AS Vector2f, scalar AS SINGLE, dst AS Vector2f)

''' @brief Divides a vector by a scalar factor: dst = src / scalar.
''' @param src Source vector.
''' @param scalar Scaling divisor.
''' @param dst Destination vector.
DECLARE SUB Vector2f_Divide (src AS Vector2f, scalar AS SINGLE, dst AS Vector2f)

''' @brief Negates a vector: dst = -src.
''' @param src Source vector.
''' @param dst Destination vector.
DECLARE SUB Vector2f_Negate (src AS Vector2f, dst AS Vector2f)

''' @brief Inverts the horizontal direction of a vector.
''' @param src The source vector.
''' @param dst The destination vector.
DECLARE SUB Vector2f_FlipHorizontal (src AS Vector2f, dst AS Vector2f)

''' @brief Inverts the vertical direction of a vector.
''' @param src The source vector.
''' @param dst The destination vector.
DECLARE SUB Vector2f_FlipVertical (src AS Vector2f, dst AS Vector2f)

''' @brief Computes the squared Euclidean length of a vector.
''' @param src The vector.
''' @return The squared length (x*x + y*y).
DECLARE FUNCTION Vector2f_LengthSquared (src AS Vector2f) AS SINGLE

''' @brief Computes the Euclidean length (magnitude) of a vector.
''' @param src The vector.
''' @return The length of the vector.
DECLARE FUNCTION Vector2f_Length (src AS Vector2f) AS SINGLE

''' @brief Computes the squared distance between two vectors.
''' @param a First vector.
''' @param b Second vector.
''' @return Squared distance between a and b.
DECLARE FUNCTION Vector2f_DistanceSquared (a AS Vector2f, b AS Vector2f) AS SINGLE

''' @brief Computes the Euclidean distance between two vectors.
''' @param a First vector.
''' @param b Second vector.
''' @return Distance between a and b.
DECLARE FUNCTION Vector2f_Distance (a AS Vector2f, b AS Vector2f) AS SINGLE

''' @brief Computes the dot product of two vectors.
''' @param a First vector.
''' @param b Second vector.
''' @return Dot product (a.x * b.x + a.y * b.y).
DECLARE FUNCTION Vector2f_DotProduct (a AS Vector2f, b AS Vector2f) AS SINGLE

''' @brief Computes the 2D cross product (perp-dot product) of two vectors.
''' @param a First vector.
''' @param b Second vector.
''' @return 2D cross product scalar (a.x * b.y - a.y * b.x).
DECLARE FUNCTION Vector2f_CrossProduct (a AS Vector2f, b AS Vector2f) AS SINGLE

''' @brief Normalizes a vector to unit length.
''' @param src Source vector.
''' @param dst Destination vector (unit length, or zero if src length is 0).
DECLARE SUB Vector2f_Normalize (src AS Vector2f, dst AS Vector2f)

''' @brief Linearly interpolates between vector a and vector b: dst = a + (b - a) * t.
''' @param a Starting vector (t = 0).
''' @param b Ending vector (t = 1).
''' @param t Interpolation parameter.
''' @param dst Destination vector.
DECLARE SUB Vector2f_Lerp (a AS Vector2f, b AS Vector2f, t AS SINGLE, dst AS Vector2f)

''' @brief Rotates a 2D vector by an angle in radians.
''' @param src Source vector.
''' @param angleRadians Angle of rotation in radians.
''' @param dst Destination vector.
DECLARE SUB Vector2f_Rotate (src AS Vector2f, angleRadians AS SINGLE, dst AS Vector2f)

''' @brief Reflects a vector off a surface with the given unit normal: dst = src - 2 * dot(src, normal) * normal.
''' @param src Incident vector.
''' @param normal Surface unit normal vector.
''' @param dst Destination reflected vector.
DECLARE SUB Vector2f_Reflect (src AS Vector2f, normal AS Vector2f, dst AS Vector2f)

''' @brief Returns the angle of a 2D vector in radians (-pi to pi).
''' @param src The vector.
''' @return Angle in radians.
DECLARE FUNCTION Vector2f_Angle (src AS Vector2f) AS SINGLE

''' @brief Creates a 2D vector from an angle and length.
''' @param angleRadians Angle in radians.
''' @param length Length/magnitude of the vector.
''' @param dst Destination vector.
DECLARE SUB Vector2f_FromAngle (angleRadians AS SINGLE, length AS SINGLE, dst AS Vector2f)

''' @brief Checks if a vector is null (0, 0).
''' @param src The vector to check.
''' @return _TRUE if both components are 0, _FALSE otherwise.
DECLARE FUNCTION Vector2f_IsNull (src AS Vector2f) AS _BYTE

''' @brief Checks if two vectors are equal.
''' @param a First vector.
''' @param b Second vector.
''' @return _TRUE if both components match, _FALSE otherwise.
DECLARE FUNCTION Vector2f_IsEqual (a AS Vector2f, b AS Vector2f) AS _BYTE

''' @brief Clamps the magnitude of a vector to a maximum length.
''' @param src Source vector.
''' @param maxLength Maximum allowed length.
''' @param dst Destination vector.
DECLARE SUB Vector2f_ClampLength (src AS Vector2f, maxLength AS SINGLE, dst AS Vector2f)
