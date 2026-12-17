using { /Verse.org/SceneGraph }
using { /Verse.org/SpatialMath }

# entity の大きさを Size 倍にする（位置と向きはそのまま）
(Body:entity).SetUniformScale<public>(Size:float):void =
    Current := Body.GetLocalTransform()
    Body.SetLocalTransform(transform{Translation := Current.Translation, Rotation := Current.Rotation, Scale := vector3{Forward := Size, Left := Size, Up := Size}})
