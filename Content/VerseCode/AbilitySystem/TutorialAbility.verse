using { /UnrealEngine.com/Abilities }

# Verse で作るアビリティ（中身の無い最小の例）
#   ability は「コンテキストの型」と「効果の型」を型パラメーターで受け取るクラス。ここではどちらも公式の基本の型を渡している
#   MakeContext / MakeAbility で、使うたびに作るコンテキストと効果の entity を決める
tutorial_ability<public> := class(ability(ability_context, ability_effect)):
    MakeContext<override>()<transacts>:ability_context = ability_context{}
    MakeAbility<override>()<transacts>:ability_effect = ability_effect{}
