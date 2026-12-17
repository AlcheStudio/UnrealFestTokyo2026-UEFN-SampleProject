using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }

using { UtilitySystem }
using { ZoneSystem }

# 役割：ゾーンに入ったプレイヤーのカメラを、子 entity に付けたカメラに切り替える。出たら元に戻す
#       子 entity のカメラは「見本」。入ったプレイヤーごとに、同じ種類・同じ設定のカメラを見本の子 entity として作り、その人の director に AddCamera で足す
#       （1 台を全員で使うと、追従のモディファイアーが同じカメラに積み重なるため）
#       出たら AddCamera の cancelable を Cancel し、元のカメラへ戻り終わってから、作ったカメラの entity を消す
#       出入りは camera_target_event として SendDown でも流す（camera_*_follow_component が、作ったカメラにモディファイアーを積む）
#       追従の対象（キャラクター entity）は入った瞬間に detector の FindCharacterEntity で取る。分からなければ追従なしでカメラだけ切り替える
# 置き方：エディターでゾーンの entity に付ける
# 子：見本のカメラ（perspective / orthographic / physical）と、camera_*_follow_component などを付けた entity を 1 つ
# 同じ entity：OverlapAll のメッシュ、volume_detector_component
# 前提・知らせ：volume_entered_event / volume_exited_event を OnReceive で受ける。camera_target_event を SendDown で送る
camera_zone_component<public> := class<final_super>(component):

    # カメラの優先度（高いほど優先される）
    @editable_number(int):
        MinValue := option{0}
        MaxValue := option{1000}
        ToolTip := ZonePriorityTip
        Categories := array{CameraCategory}
    Priority<public>:int = 100

    # 入るとき・出るときのカメラの移り方
    @editable:
        ToolTip := ZoneBlendKindTip
        Categories := array{CameraCategory}
    BlendKind<public>:camera_blend_kind = camera_blend_kind.Smooth

    # 入るとき・出るときに、カメラが移り終わるまでの秒数（Cut のときは使わない）
    @editable_number(float):
        MinValue := option{0.0}
        MaxValue := option{10.0}
        ToolTip := ZoneBlendSecondsTip
        Categories := array{CameraCategory}
    BlendSeconds<public>:float = 0.5

    # ゾーンの中にいるプレイヤーごとの、専用のカメラ
    var Sessions<private>:[player]camera_zone_session = map{}
    # 「キャラクター entity が分からない」「カメラを作れない」を、それぞれ 1 回だけ Print するため
    var WarnedNoTarget<private>:logic = false
    var WarnedNoCamera<private>:logic = false

    OnBeginSimulation<override>():void =
        (super:)OnBeginSimulation()
        Entity.CheckVolumeDetector("camera_zone")

    OnEndSimulation<override>():void =
        for (Player -> Session : Sessions):
            Close(Session)
            Session.CameraEntity.RemoveFromParent()
        set Sessions = map{}

        (super:)OnEndSimulation()

    # 自分の entity のボリュームの出入りだけに反応する。消費しない
    OnReceive<override>(SceneEvent:scene_event):logic =
        if (Entered := volume_entered_event[SceneEvent], Entered.Volume = Entity):
            HandleEntered(Entered.Player)
        else if (Exited := volume_exited_event[SceneEvent], Exited.Volume = Entity):
            HandleExited(Exited.Player)
        false

    HandleEntered<private>(Player:player):void =
        if (Sessions[Player]):
            return

        if (Template := FindZoneCamera[]):
            Open(Player, Template)
        else if (not WarnedNoCamera?):
            set WarnedNoCamera = true
            Entity.AreaPrint("[camera_zone] 子 entity に perspective / orthographic / physical のカメラが見つからないので、切り替えなかった")

    # 見本のカメラをコピーして、Player 専用のカメラを見本の子 entity として作る。director に足すのは Activate
    Open<private>(Player:player, Template:camera_component):void =
        CameraEntity := entity{}
        if (Camera := Template.CopyFor[CameraEntity, MakeCameraTransition(BlendKind, BlendSeconds)]):
            Target := option{Entity.GetComponent[volume_detector_component].FindCharacterEntity[Player]}
            if (not Target? and not WarnedNoTarget?):
                set WarnedNoTarget = true
                Entity.AreaPrint("[camera_zone] キャラクターの entity が分からないので、追従なしでカメラだけ切り替えた")

            # 見本のカメラの子にする（見本と同じ位置・向きになる）
            CameraEntity.AddComponents(array{Camera})
            Template.Entity.AddEntities(array{CameraEntity})

            Session := camera_zone_session{Player := Player, CameraEntity := CameraEntity, Camera := Camera, Target := Target}
            if (set Sessions[Player] = Session) {}
            spawn{Activate(Session)}

    # シーンに入ったカメラにモディファイアーを積んでから、プレイヤーの director に足す
    Activate<private>(Session:camera_zone_session)<suspends>:void =
        # シーンに入る前のカメラは、積んだモディファイアーが効かず、AddCamera も失敗する。1 フレーム待つ
        Sleep(0.0)
        if (Session.Closed?):
            return

        Entity.SendDown(Session.MakeEvent(Self, true))
        if:
            Director := Session.Player.FindCameraDirector[]
            Added := Director.AddCamera[Session.Camera, Priority]
        then:
            set Session.Added = option{Added}
        else:
            Entity.AreaPrint("[camera_zone] プレイヤーの camera_director_component に足せなかった")

    HandleExited<private>(Player:player):void =
        if (Session := Sessions[Player]):
            set Sessions = Sessions.WithoutPlayer(Player)
            Close(Session)
            spawn{Release(Session)}

    # director から外し、出たことを知らせる。Activate の途中で出たときは、あとから足さない
    Close<private>(Session:camera_zone_session):void =
        set Session.Closed = true
        if (Added := Session.Added?):
            Added.Cancel()
        set Session.Added = false
        Entity.SendDown(Session.MakeEvent(Self, false))

    # 元のカメラへ戻るブレンドの途中で消さないよう、ブレンドの時間より長く待ってから、カメラの entity を消す
    Release<private>(Session:camera_zone_session)<suspends>:void =
        Sleep(BlendSeconds + 2.0)
        Session.CameraEntity.RemoveFromParent()

    # 子 entity のうち、最初に見つかったカメラを見本にする（無ければ失敗）
    FindZoneCamera<private>()<decides><transacts>:camera_component =
        first:
            Child : Entity.GetEntities()
            Child.GetComponent[camera_component]

# ゾーンに入っているプレイヤー 1 人ぶんの、専用のカメラ
camera_zone_session<internal> := class:
    Player<internal>:player
    # このプレイヤー専用に作ったカメラの entity（見本のカメラの entity の子）
    CameraEntity<internal>:entity
    Camera<internal>:camera_component
    # 追従の対象（キャラクター entity）
    Target<internal>:?entity
    # AddCamera の戻り値（足す前は false）
    var Added<internal>:?cancelable = false
    # 出た、または終わった（Activate の途中で出たときに、あとから足さないため）
    var Closed<internal>:logic = false

    MakeEvent<internal>(Zone:camera_zone_component, Entered:logic):camera_target_event =
        camera_target_event{Zone := Zone, Player := Player, Camera := Camera, Target := Target, Entered := Entered}
