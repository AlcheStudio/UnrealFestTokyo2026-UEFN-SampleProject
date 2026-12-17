using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }

using { UtilitySystem }

# 役割：効果が続いているあいだ、同じ entity のキューブを ActiveColor に光らせ、終わったら IdleColor に戻す
#       OnReceive は待てないので、時間のかかる処理は spawn で別の流れとして動かす。終わるときは StopSignal で止めて色を戻す
# 置き方：エディターで ability_pad_component の entity か、その子孫に付ける
# 同じ entity：SM_TutorialCube か SM_TutorialVolumeCube
ability_glow_effect_component<public> := class<final_super>(component):

    # 効果中の色
    @editable:
        ToolTip := GlowEffectActiveColorTip
        Categories := array{AbilityCategory}
    ActiveColor<public>:color = color{R := 1.0, G := 0.3, B := 1.0}

    # 使える状態の色
    @editable:
        ToolTip := GlowEffectIdleColorTip
        Categories := array{AbilityCategory}
    IdleColor<public>:color = color{R := 0.2, G := 0.6, B := 1.0}

    # 光っている最中か（重ねて光らせない）
    var Glowing<private>:logic = false
    # 終わるときに光りを止める合図
    StopSignal<private>:event() = event(){}

    OnBeginSimulation<override>():void =
        (super:)OnBeginSimulation()
        Entity.PaintCube(IdleColor)

    OnEndSimulation<override>():void =
        StopSignal.Signal()
        Entity.PaintCube(IdleColor)
        (super:)OnEndSimulation()

    OnReceive<override>(SceneEvent:scene_event):logic =
        if (Used := ability_used_event[SceneEvent], not Glowing?):
            spawn{Glow(Used.DurationSeconds)}
        false

    Glow<private>(DurationSeconds:float)<suspends>:void =
        set Glowing = true
        defer:
            set Glowing = false
            Entity.PaintCube(IdleColor)

        Entity.PaintCube(ActiveColor)

        race:
            Sleep(DurationSeconds)
            StopSignal.Await()
