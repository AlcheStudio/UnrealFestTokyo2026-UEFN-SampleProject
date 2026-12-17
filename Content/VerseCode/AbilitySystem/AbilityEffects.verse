using { /Verse.org/SceneGraph }
using { /Verse.org/Simulation }
using { /Verse.org/SpatialMath }
using { /Fortnite.com/Characters }

# ability_used_event を受け取って、使ったプレイヤーに何かをする「効果」のコンポーネントたち
# どれもパッドの entity（または子孫）に付ける。付け替えるだけでアビリティの効果が変わる
# 見た目だけの効果は AbilityGlowEffect.verse

# 役割：使ったプレイヤーの体力を Amount 回復する
# 置き方：エディターで ability_pad_component の entity か、その子孫に付ける
ability_heal_effect_component<public> := class<final_super>(component):

    # 回復量
    @editable_number(float):
        MinValue := option{0.0}
        MaxValue := option{1000.0}
        ToolTip := HealEffectAmountTip
        Categories := array{AbilityCategory}
    Amount<public>:float = 30.0

    OnReceive<override>(SceneEvent:scene_event):logic =
        if (Used := ability_used_event[SceneEvent], Character := Used.Character):
            Character.Heal(Amount)
        false

# 役割：使ったプレイヤーに Amount のダメージを与える
# 置き方：エディターで ability_pad_component の entity か、その子孫に付ける
ability_damage_effect_component<public> := class<final_super>(component):

    # ダメージ量
    @editable_number(float):
        MinValue := option{0.0}
        MaxValue := option{1000.0}
        ToolTip := DamageEffectAmountTip
        Categories := array{AbilityCategory}
    Amount<public>:float = 20.0

    OnReceive<override>(SceneEvent:scene_event):logic =
        if (Used := ability_used_event[SceneEvent], Character := Used.Character):
            Character.Damage(Amount)
        false

# 役割：使ったプレイヤーを上へ打ち上げる（速さを直接入れる）
# 置き方：エディターで ability_pad_component の entity か、その子孫に付ける
ability_launch_effect_component<public> := class<final_super>(component):

    # 打ち上げる速さ（メートル / 秒）
    @editable_number(float):
        MinValue := option{0.0}
        MaxValue := option{200.0}
        ToolTip := LaunchEffectLaunchSpeedTip
        Categories := array{AbilityCategory}
    LaunchSpeed<public>:float = 20.0

    OnReceive<override>(SceneEvent:scene_event):logic =
        if (Used := ability_used_event[SceneEvent], Character := Used.Character):
            Character.SetLinearVelocity(vector3{Up := LaunchSpeed})
        false
