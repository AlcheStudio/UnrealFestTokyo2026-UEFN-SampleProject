using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }
using { /Fortnite.com/Characters }

# 役割：レーザーでキャラクターを狙っているあいだ、Interval 秒ごとにダメージを与える
#       狙い始め（laser_locked_event）で狙う相手を覚え、止まると（laser_released_event）忘れる
#       OnLocked / OnReleased は待てないので、相手を書き換えて LockChangedEvent を Signal するだけにし、ダメージは OnSimulate で与える
#       相手が替わったときは「止めた → 狙い始めた」が続けて届くが、OnSimulate は起きるたびに今の相手を読み直すので、最後の相手だけを狙う
# 置き方：エディターで entity に付ける
# 同じ entity：laser_eye_component
laser_damage_reaction_component<public> := class(laser_reaction_component):

    # 1 回のダメージ
    @editable_number(float):
        MinValue := option{0.0}
        MaxValue := option{1000.0}
        ToolTip := DamageReactionAmountTip
        Categories := array{LaserCategory}
    Amount<public>:float = 5.0

    # ダメージを与える間隔（秒）
    @editable_number(float):
        MinValue := option{0.1}
        MaxValue := option{60.0}
        ToolTip := DamageReactionIntervalTip
        Categories := array{LaserCategory}
    Interval<public>:float = 0.5

    # 今狙っている相手（キャラクターを狙っていなければ false）
    var Locked<private>:?fort_character = false
    # Locked が変わった
    LockChangedEvent<private>:event() = event(){}

    OnSimulate<override>()<suspends>:void =
        loop:
            if (Character := Locked?):
                # 相手が変わるまでダメージを与え続ける（変わったら race が DamageLoop をキャンセルする）
                race:
                    LockChangedEvent.Await()
                    DamageLoop(Character)
            else:
                LockChangedEvent.Await()

    OnLocked<override>(Aim:laser_aim):void =
        set Locked = Aim.Character
        LockChangedEvent.Signal()

    OnReleased<override>():void =
        set Locked = false
        LockChangedEvent.Signal()

    DamageLoop<private>(Character:fort_character)<suspends>:void =
        loop:
            Character.Damage(Amount)
            Sleep(Interval)
