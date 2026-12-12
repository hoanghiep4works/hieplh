"""Chỉnh AndroidManifest sau 'flutter create': tên app và quyền dùng giọng đọc."""
from pathlib import Path

path = Path("android/app/src/main/AndroidManifest.xml")
xml = path.read_text(encoding="utf-8")
xml = xml.replace('android:label="tin_hoc_nhi"', 'android:label="Tin Học Nhí"')

intent = '<intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>'
if "TTS_SERVICE" not in xml:
    if "<queries>" in xml:
        xml = xml.replace("<queries>", "<queries>\n        " + intent, 1)
    else:
        xml = xml.replace("</manifest>", f"    <queries>{intent}</queries>\n</manifest>")
path.write_text(xml, encoding="utf-8")
