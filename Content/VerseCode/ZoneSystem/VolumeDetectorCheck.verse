using { /Verse.org/SceneGraph }

# 同じ entity に volume_detector_component が無いことを Print で知らせる（受け取り側の置き忘れに気付くため）
# OnSimulate で detector を GetComponent して待つ component は、取れなかったときにこれを呼ぶ
NoVolumeDetectorPrint<public>(Label:string):void =
    Print("[{Label}] 同じ entity に volume_detector_component がありません。付けるまで出入りを受け取れません")

# 開始時に、同じ entity に volume_detector_component があるか確かめる（OnReceive で受け取る component が OnBeginSimulation で呼ぶ）
(InEntity:entity).CheckVolumeDetector<public>(Label:string):void =
    if (not InEntity.GetComponent[volume_detector_component]):
        NoVolumeDetectorPrint(Label)
