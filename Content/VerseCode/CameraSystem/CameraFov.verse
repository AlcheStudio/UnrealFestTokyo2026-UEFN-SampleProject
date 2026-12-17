using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }
using { /Verse.org/SpatialMath }

# 役割：同じ entity の perspective_camera_component の画角を、度で指定して入れる
#       FieldOfView はラジアンなので DegreesToRadians で直す
# 置き方：エディターで camera_zone_component の子 entity（見本のカメラを付けた entity）に付ける
# 同じ entity：perspective_camera_component
camera_fov_component<public> := class<final_super>(component):

    # 水平の画角（度）
    @editable_number(float):
        MinValue := option{1.0}
        MaxValue := option{179.0}
        ToolTip := FovDegreesTip
        Categories := array{CameraCategory}
    FovDegrees<public>:float = 90.0

    OnBeginSimulation<override>():void =
        (super:)OnBeginSimulation()
        if (Camera := Entity.GetComponent[perspective_camera_component]):
            set Camera.FieldOfView = DegreesToRadians(FovDegrees)
