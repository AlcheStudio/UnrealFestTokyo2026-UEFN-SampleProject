using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Playspaces }
using { /UnrealEngine.com/Temporary/SpatialMath }

using { UtilitySystem }

using { VerseAsset.Mesh }

# 役割：同じ entity のメッシュの範囲にプレイヤーが入った / 出たことを、1 か所でまとめて調べて知らせる
#       ボリュームを使う展示はすべてこれを同じ entity に置き、自分では重なりを調べない（継承もしない）
#       PollInterval 秒ごとに 2 通りで調べ、どちらかで見つかれば「中にいる」とする
#         問い合わせ：FindOverlapHits で今重なっている entity を調べる（キャラクターの entity も分かる）
#         位置：プレイヤーのキャラクターの位置が、メッシュの範囲（100cm の箱 × Scale、底面が原点）に入っているか
#               SM_TutorialCylinder なら円柱、それ以外は箱として調べる。回転は見ない
#       変わったときだけ volume_entered_event / volume_exited_event を SendUp し、PlayerEnteredEvent / PlayerExitedEvent も鳴らす
#       ラウンドが始まったら調べ始め、ラウンドが終わると止まる（fort_round_manager）
#       ラウンドが終わるときとシミュレーションが終わるときは、まだ中にいるプレイヤーぶんの volume_exited_event を送ってから片付ける
# 置き方：エディターで entity に付ける
# 親：受け取り側の component（任意。SendUp は親にも届く）
# 同じ entity：OverlapAll のメッシュ（SM_TutorialVolumeCube か SM_TutorialCylinder）、受け取り側の component
# 前提・知らせ：volume_entered_event / volume_exited_event を SendUp で送る。PlayerEnteredEvent / PlayerExitedEvent を鳴らす
#       外からは GetComponent で取り、GetPlayersInside / IsInside / InsideCount / FindCharacterEntity / WaitUntilLeft を使う
volume_detector_component<public> := class<final_super>(component):

    # 出入りを調べる間隔（秒）
    @editable_number(float):
        MinValue := option{0.05}
        MaxValue := option{60.0}
        ToolTip := VolumeDetectorPollIntervalTip
        Categories := array{ZoneCategory}
    PollInterval<public>:float = 0.25

    # 位置で調べるときに、範囲の上下に足す余裕（cm）。薄い床で使うときは大きくする
    @editable_number(float):
        MinValue := option{0.0}
        MaxValue := option{2000.0}
        ToolTip := VolumeDetectorHeightMarginTip
        Categories := array{ZoneCategory}
    HeightMargin<public>:float = 100.0

    PlayerEnteredEventInternal<private><final>:event(player) = event(player){}
    PlayerExitedEventInternal<private><final>:event(player) = event(player){}

    # プレイヤーが入った（Await / Subscribe する。Signal できるのはこの component だけ）
    PlayerEnteredEvent<public><final>:listenable(player) = MakeProxyListenable(PlayerEnteredEventInternal)

    # プレイヤーが出た（終わるときは、まだ中にいた人ぶんも届く）
    PlayerExitedEvent<public><final>:listenable(player) = MakeProxyListenable(PlayerExitedEventInternal)

    # 中にいるプレイヤーごとの、キャラクターとキャラクターの entity
    var Inside<private>:[player]volume_occupant = map{}

    # ラウンドごとに RunRound を動かす購読 / ラウンド終了で全員を出す購読（OnEndSimulation で Cancel）
    var RoundSubscription<private>:?cancelable = false
    var RoundEndSubscription<private>:?cancelable = false

    OnBeginSimulation<override>():void =
        (super:)OnBeginSimulation()
        if (Mesh := Entity.GetComponent[mesh_component]):
            # 重なりを取るので Collidable は true にする（OverlapAll のメッシュなのでプレイヤーは止まらない）
            set Mesh.Collidable = true
            set Mesh.Queryable = true

        set RoundSubscription = Entity.SubscribeRounds(RunRound)
        set RoundEndSubscription = Entity.SubscribeRoundEnds(LeaveAll)

    OnEndSimulation<override>():void =
        if (Subscription := RoundSubscription?):
            Subscription.Cancel()
        set RoundSubscription = false

        if (EndSubscription := RoundEndSubscription?):
            EndSubscription.Cancel()
        set RoundEndSubscription = false

        LeaveAll()

        (super:)OnEndSimulation()

    # 今ボリュームにいるプレイヤー（並び順は決まっていない）
    GetPlayersInside<public>()<transacts>:[]player =
        for (Player -> Occupant : Inside):
            Player

    # 今ボリュームにいる人数
    InsideCount<public>()<transacts>:int =
        GetPlayersInside().Length

    # Player が今ボリュームの中にいれば成功する
    IsInside<public>(Player:player)<decides><transacts>:void =
        Inside[Player]

    # 中にいる Player のキャラクター entity（アビリティやカメラの対象に使う）。中にいないか、分からなければ失敗する
    FindCharacterEntity<public>(Player:player)<decides><transacts>:entity =
        Inside[Player].CharacterEntity?

    # Player が出るまで待つ（いなければすぐ戻る）
    WaitUntilLeft<public>(Player:player)<suspends>:void =
        if (Inside[Player]):
            loop:
                Left := PlayerExitedEvent.Await()
                if (Left = Player):
                    break

    RunRound<private>()<suspends>:void =
        loop:
            Sleep(PollInterval)
            Poll()

    # 今中にいるプレイヤーを調べ、前回と変わった人だけ Enter / Leave する
    Poll<private>():void =
        var Found:[player]volume_occupant = map{}

        for (Hit : Entity.FindOverlapHits(), Other := Hit.TargetComponent.Entity, Character := Other.FindCharacter[], Player := player[Character.GetAgent[]]):
            if (set Found[Player] = volume_occupant{Character := Character, CharacterEntity := option{Other}}) {}

        if (Playspace := Entity.GetPlayspaceForEntity[]):
            Area := FromTransform(Entity.GetGlobalTransform())
            IsCylinder := logic{Entity.GetComponent[SM_TutorialCylinder]}
            for (Player : Playspace.GetPlayers(), not Found[Player], Character := Player.GetFortCharacter[], Character.IsActive[]):
                if (IsInsideArea(Area, Character.GetTransform().Translation, IsCylinder)?):
                    Occupant := volume_occupant{Character := Character, CharacterEntity := option{Character.GetEntity[]}}
                    if (set Found[Player] = Occupant) {}

        for (Player -> Occupant : Found, not Inside[Player]):
            Enter(Player, Occupant)
        for (Player -> Occupant : Inside, not Found[Player]):
            Leave(Player)

    # 位置が範囲に入っているか（100cm の箱 × Scale、原点は底面中央。高さはキャラクターの中心が上に出るぶん HeightMargin の余裕を持たせる）
    IsInsideArea<private>(Area:transform, Position:vector3, IsCylinder:logic)<transacts>:logic =
        DeltaX := Position.X - Area.Translation.X
        DeltaY := Position.Y - Area.Translation.Y
        HalfX := 50.0 * Area.Scale.X
        HalfY := 50.0 * Area.Scale.Y
        Bottom := Area.Translation.Z - HeightMargin
        Top := Area.Translation.Z + 100.0 * Area.Scale.Z + HeightMargin

        # 円柱は X と Y を同じ Scale にして置く前提（半径は X の半分）
        InPlane := if (IsCylinder?):
            logic{DeltaX * DeltaX + DeltaY * DeltaY <= HalfX * HalfX}
        else:
            logic{Abs(DeltaX) <= HalfX and Abs(DeltaY) <= HalfY}

        logic{InPlane? and Position.Z >= Bottom and Position.Z <= Top}

    Enter<private>(Player:player, Occupant:volume_occupant):void =
        if (not Inside[Player], set Inside[Player] = Occupant):
            Entity.SendUp(volume_entered_event{Player := Player, Character := Occupant.Character, Volume := Entity})
            PlayerEnteredEventInternal.Signal(Player)

    Leave<private>(Player:player):void =
        if (Occupant := Inside[Player]):
            set Inside = Inside.WithoutPlayer(Player)

            Entity.SendUp(volume_exited_event{Player := Player, Character := Occupant.Character, Volume := Entity})
            PlayerExitedEventInternal.Signal(Player)

    # まだ中にいるプレイヤー全員に、ふつうの退出（volume_exited_event と PlayerExitedEvent）を送って空にする
    LeaveAll<private>():void =
        for (Player -> Occupant : Inside):
            Entity.SendUp(volume_exited_event{Player := Player, Character := Occupant.Character, Volume := Entity})
            PlayerExitedEventInternal.Signal(Player)

        set Inside = map{}

# ボリュームの中にいるプレイヤー 1 人ぶん
volume_occupant<internal> := struct:
    Character:fort_character
    # キャラクターの entity（問い合わせで見つかった entity か、fort_character.GetEntity で取れたもの。分からなければ false）
    CharacterEntity:?entity
