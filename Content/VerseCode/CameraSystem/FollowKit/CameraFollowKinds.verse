using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }
using { /Verse.org/SpatialMath }
using { /Fortnite.com/SceneGraphCameras }

# カメラの追い方の派生（FollowKit）。どれを付けるかで、同じカメラが「見下ろし」「回り込み」「固定位置から目で追う」になる
# 置き方：エディターで camera_zone_component の子 entity（見本のカメラを付けた entity）に 1 つ付ける
# どれも /Fortnite.com/SceneGraphCameras の部品モディファイアーを組み合わせて作る
#   後に積んだ部品は前の結果に対して働くので、MakeModifiers が返す配列の並びがそのまま組み方になる

# 役割：入ったプレイヤーを、決まった角度と距離から見下ろして追う
#       attach（位置だけ追う）→ set rotation（決まった向きにする）→ offset（その向きの後ろへ CameraDistance 下がる）
# 置き方：エディターで camera_zone_component の子 entity（見本のカメラを付けた entity）に付ける
# 同じ entity：camera_component（見本のカメラ）
camera_fixed_angle_follow_component<public> := class(camera_follow_component):

    # プレイヤーからカメラまでの距離（cm）
    @editable_number(float):
        MinValue := option{0.0}
        MaxValue := option{10000.0}
        ToolTip := FixedFollowDistanceTip
        Categories := array{CameraCategory}
    CameraDistance<public>:float = 1200.0

    # 見下ろす角度（度。マイナスで下を向く）
    @editable_number(float):
        MinValue := option{-90.0}
        MaxValue := option{90.0}
        ToolTip := FixedFollowPitchTip
        Categories := array{CameraCategory}
    Pitch<public>:float = -50.0

    # カメラが向く方角（度。ワールドの向き）
    @editable_number(float):
        MinValue := option{-180.0}
        MaxValue := option{180.0}
        ToolTip := FixedFollowYawTip
        Categories := array{CameraCategory}
    Yaw<public>:float = 0.0

    MakeModifiers<override>(Target:entity)<transacts>:[]camera_modifier =
        array:
            AttachToPosition(Target)
            # 向きをワールドの決まった向きに置き換える
            fort_set_rotation_camera_modifier:
                Rotation := MakeRotationFromYawPitchRollDegrees(Yaw, Pitch, 0.0)
            # 今の向きの後ろへ下がる（CameraSpace なので、上で決めた向きに沿って離れる）
            fort_offset_camera_modifier:
                TranslationOffset := vector3{Left := 0.0, Up := 0.0, Forward := -CameraDistance}
                OffsetSpace := fort_camera_offset_space.CameraSpace

# 役割：入ったプレイヤーのまわりを、視点の操作で回り込めるカメラにする
#       attach（位置だけ追う）→ offset（回る中心を Height 上げる）→ boom arm（プレイヤーの視点の向きで CameraDistance 後ろへ）→ collision push（壁よけ）
# 置き方：エディターで camera_zone_component の子 entity（見本のカメラを付けた entity）に付ける
# 同じ entity：camera_component（見本のカメラ）
camera_orbit_follow_component<public> := class(camera_follow_component):

    # プレイヤーからカメラまでの距離（cm）
    @editable_number(float):
        MinValue := option{0.0}
        MaxValue := option{10000.0}
        ToolTip := OrbitFollowDistanceTip
        Categories := array{CameraCategory}
    CameraDistance<public>:float = 600.0

    # 回り込む中心の高さ（cm）
    @editable_number(float):
        MinValue := option{0.0}
        MaxValue := option{10000.0}
        ToolTip := OrbitFollowHeightTip
        Categories := array{CameraCategory}
    Height<public>:float = 150.0

    # プレイヤーが前後に動いたとき、腕の長さが元に戻る速さ（大きいほど速くついて行く）
    @editable_number(float):
        MinValue := option{0.1}
        MaxValue := option{50.0}
        ToolTip := OrbitFollowArmDampingTip
        Categories := array{CameraCategory}
    ArmDamping<public>:float = 5.0

    # 視点を操作していない間、カメラが自動でプレイヤーの後ろ（進む向き、止まっていれば向いている向き）へ回り込む
    @editable:
        ToolTip := OrbitFollowAutoRotateTip
        Categories := array{CameraCategory}
    AutoRotate<public>:logic = false

    # 壁や床にめり込むとき、カメラをプレイヤー側へ寄せる
    @editable:
        ToolTip := OrbitFollowAvoidWallsTip
        Categories := array{CameraCategory}
    AvoidWalls<public>:logic = true

    MakeModifiers<override>(Target:entity)<transacts>:[]camera_modifier =
        Follow:[]camera_modifier = array:
            AttachToPosition(Target)
            # 回る中心を足元から持ち上げる
            fort_offset_camera_modifier:
                TranslationOffset := vector3{Left := 0.0, Up := Height, Forward := 0.0}
                OffsetSpace := fort_camera_offset_space.GlobalSpace
            # プレイヤーの視点の向きで回し、後ろへ下げる。腕の長さはばね（critical damper）で戻す
            fort_boom_arm_camera_modifier:
                BoomOffset := vector3{Left := 0.0, Up := 0.0, Forward := -CameraDistance}
                BoomLengthInterpolationSettings := fort_critical_damper_camera_value_interpolation_settings{DampingFactor := ArmDamping}
                AutoRotateSettings := fort_auto_rotate_camera_modifier_settings:
                    IsEnabled := AutoRotate
                    Direction := fort_camera_auto_rotate_direction.MovementOrFacing
                    InterpolationSettings := fort_critical_damper_camera_value_interpolation_settings{DampingFactor := ArmDamping}

        if (AvoidWalls?):
            # 対象（キャラクターとその子）には当たらないようにする
            Follow + array{fort_collision_push_camera_modifier{IgnoreEntitiesAndDescendants := array{Target}}}
        else:
            Follow

# camera_framing_follow_component が、プレイヤーを画面に収めるときの動き方
camera_framing_motion<public> := enum:
    # 置いた位置から動かず、向きだけ変えて追う（パン）
    Pan
    # 向きは変えず、カメラの左右と上下に動いて追う（ドリー）
    Dolly

# 役割：見本のカメラを置いた位置から、入ったプレイヤーを画面の中に収め続ける（監視カメラ・中継カメラのような見え方）
#       framing の部品モディファイアー（panning / dolly）に、プレイヤーを追従の対象として渡す
#       プレイヤーが画面の真ん中あたり（dead zone）にいる間は動かず、外れそうになると戻す
# 置き方：エディターで camera_zone_component の子 entity（見本のカメラを付けた entity）に付け、カメラの entity をゾーンが見渡せる位置・向きに置く
# 同じ entity：camera_component（見本のカメラ）
camera_framing_follow_component<public> := class(camera_follow_component):

    # パン（その場で向きを変える）か、ドリー（左右と上下に動く）か
    @editable:
        ToolTip := FramingFollowMotionTip
        Categories := array{CameraCategory}
    Motion<public>:camera_framing_motion = camera_framing_motion.Pan

    # 画面の真ん中へ戻す速さ（大きいほど速い）
    @editable_number(float):
        MinValue := option{0.1}
        MaxValue := option{50.0}
        ToolTip := FramingFollowDampingTip
        Categories := array{CameraCategory}
    ReframeDamping<public>:float = 10.0

    MakeModifiers<override>(Target:entity)<transacts>:[]camera_modifier =
        # 対象は「entity → 重み」の map。1 人だけなので重み 1
        Targets:[entity]float = map{Target => 1.0}
        case (Motion):
            camera_framing_motion.Pan =>
                array{fort_panning_framing_camera_modifier{TargetEntities := Targets, ReframeDampingFactor := ReframeDamping}}
            camera_framing_motion.Dolly =>
                array{fort_dolly_framing_camera_modifier{TargetEntities := Targets, ReframeDampingFactor := ReframeDamping}}
