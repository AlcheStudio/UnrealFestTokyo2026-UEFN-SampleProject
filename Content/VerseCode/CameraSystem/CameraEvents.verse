using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }

# カメラゾーンにプレイヤーが出入りした
# 向き：camera_zone_component がゾーンの entity から SendDown。受け手：子 entity の camera_*_follow_component / camera_layer_bob_component。消費しない
camera_target_event<public> := class(scene_event):
    # 送り元のゾーン
    Zone<public>:camera_zone_component
    # 出入りしたプレイヤー
    Player<public>:player
    # このプレイヤー専用のカメラ（見本のカメラの entity の子にある。出たあとで消える）
    Camera<public>:camera_component
    # 追従の対象（出入りしたプレイヤーのキャラクター entity）。分からないときは false
    Target<public>:?entity
    # true：入った / false：出た
    Entered<public>:logic
