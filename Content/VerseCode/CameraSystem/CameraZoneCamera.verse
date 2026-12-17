using { /Verse.org/SceneGraph }

# camera_zone_component がカメラを切り替えるときのブレンドの種類
camera_blend_kind<public> := enum:
    # 一定の速さで移る
    Linear
    # ゆっくり出て、ゆっくり止まる（smoothstep）
    Smooth
    # Smooth よりさらに出だしと止まりがなめらか（smootherstep）
    Smoother
    # ブレンドせず、すぐに切り替える（秒数は使わない）
    Cut

# Kind と秒数から、カメラの切り替えに使う camera_transition を作る
MakeCameraTransition<internal>(Kind:camera_blend_kind, Seconds:float)<transacts>:camera_transition =
    case (Kind):
        camera_blend_kind.Linear =>
            camera_transition{Blend := camera_mode_blend_linear{}, Duration := Seconds}
        camera_blend_kind.Smooth =>
            camera_transition{Blend := camera_mode_blend_smoothstep{}, Duration := Seconds}
        camera_blend_kind.Smoother =>
            camera_transition{Blend := camera_mode_blend_smootherstep{}, Duration := Seconds}
        camera_blend_kind.Cut =>
            camera_transition{Blend := camera_mode_blend_pop{}, Duration := 0.0}

# 役割：camera_zone_component がプレイヤーごとに作るカメラ（種類ごとに 1 つ）
#       入るとき（GetEnterTransition）も出るとき（GetExitTransition）も Transition でブレンドする
#       出ていく側の GetExitTransition は、入ってくる側の GetEnterTransition より優先される
# 置き方：実行時に作られる（CopyFor）
camera_zone_perspective_camera<internal> := class(perspective_camera_component):
    Transition<internal>:camera_transition

    GetEnterTransition<override>(SourceCamera:camera_component)<transacts><decides>:camera_transition =
        Transition

    GetExitTransition<override>(DestinationCamera:camera_component)<transacts><decides>:camera_transition =
        Transition

camera_zone_orthographic_camera<internal> := class(orthographic_camera_component):
    Transition<internal>:camera_transition

    GetEnterTransition<override>(SourceCamera:camera_component)<transacts><decides>:camera_transition =
        Transition

    GetExitTransition<override>(DestinationCamera:camera_component)<transacts><decides>:camera_transition =
        Transition

camera_zone_physical_camera<internal> := class(physical_camera_component):
    Transition<internal>:camera_transition

    GetEnterTransition<override>(SourceCamera:camera_component)<transacts><decides>:camera_transition =
        Transition

    GetExitTransition<override>(DestinationCamera:camera_component)<transacts><decides>:camera_transition =
        Transition

# Source と同じ種類・同じ設定のカメラを、CameraEntity に付ける用に作る（perspective / orthographic / physical。ほかの種類なら失敗する）
# 作ったカメラは、入るとき・出るとき Transition でブレンドする
# CameraModifiers の中身はコピーしない（エディターで見本に積んだモディファイアーは引き継がれない）
(Source:camera_component).CopyFor<internal>(CameraEntity:entity, Transition:camera_transition)<decides><transacts>:camera_component =
    Copy := Source.CopyKindFor(CameraEntity, Transition)?
    set Copy.NearClippingPlaneDistance = Source.NearClippingPlaneDistance
    Copy

(Source:camera_component).CopyKindFor<internal>(CameraEntity:entity, Transition:camera_transition)<transacts>:?camera_component =
    if (Perspective := perspective_camera_component[Source]):
        option{camera_zone_perspective_camera{Entity := CameraEntity, Transition := Transition, FieldOfView := Perspective.FieldOfView}}
    else if (Orthographic := orthographic_camera_component[Source]):
        option{camera_zone_orthographic_camera{Entity := CameraEntity, Transition := Transition, OrthographicProjectionWidth := Orthographic.OrthographicProjectionWidth}}
    else if (Physical := physical_camera_component[Source]):
        option{camera_zone_physical_camera{Entity := CameraEntity, Transition := Transition, Body := Physical.Body, Lens := Physical.Lens}}
    else:
        false
