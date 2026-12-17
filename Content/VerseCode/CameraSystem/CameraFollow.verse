using { /Verse.org/SceneGraph }
using { /Fortnite.com/SceneGraphCameras }

# camera_target_event を受け取って、ゾーンがプレイヤーごとに作ったカメラに「プレイヤーを追うモディファイアー」を積むコンポーネントたち
# どれを付けるかで、同じカメラが「見下ろし」にも「回り込み」にもなる
# カメラはプレイヤーごとに別なので、積んだモディファイアーはその人のカメラにだけ効く。出たらカメラごと消えるので、外す処理は要らない
# 置き方：エディターで camera_zone_component の子 entity（見本のカメラを付けた entity）に付ける

# 役割：入ったプレイヤーのカメラに、派生（FollowKit）が MakeModifiers で決めたモディファイアーを、決めた順に積む基底
# 置き方：直接は置かない（派生を置く）
# 同じ entity：camera_component（見本のカメラ）
camera_follow_component<public> := class<abstract><final_super>(component):

    # Target を追うモディファイアーを、積む順に返す（後に積んだものは、前のものの結果に対して働く）
    MakeModifiers<protected>(Target:entity)<transacts>:[]camera_modifier

    # 派生が最初に積む共通の部品：Target の位置にだけ付ける（Target が回ってもカメラは回らない）
    AttachToPosition<protected>(Target:entity)<transacts>:camera_modifier =
        fort_attach_to_entity_camera_modifier:
            TargetEntity := Target
            ShouldFollowTranslation := true
            ShouldFollowOrientation := false

    OnReceive<override>(SceneEvent:scene_event):logic =
        if:
            Changed := camera_target_event[SceneEvent]
            Changed.Entered?
            Target := Changed.Target?
            # 自分の entity（見本のカメラ）から作られたカメラだけに積む
            Changed.Camera.Entity.GetParent[] = Entity
        then:
            # AddModifier はスタックの末尾に足す。返した順に足せば、その順に評価される
            Modifiers := MakeModifiers(Target)
            for (Modifier : Modifiers):
                Changed.Camera.CameraModifiers.AddModifier(Modifier)
        false
