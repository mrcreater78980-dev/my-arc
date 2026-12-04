# MY ARC — шинэ веб хувилбар

Эх суурь: хэрэглэгчийн өгсөн `my-arc-main.zip`. Шинэ код энэ `my-arc-main` хавтсанд байна.
Өмнөх `MY_ARC_APP` хавтас болон татаж авсан эх ZIP өөрчлөгдөөгүй.

## Нэмэгдсэн боломжууд

- Шинэ чиглэл бүрийн roadmap хоосон эхэлнэ. Алхмаа нэмэх, засах, устгах, чирч дарааллыг солих боломжтой. Хувь нь дууссан алхмаас бодогдоно.
- Чиглэл эсвэл алхам доор огноотой тэмдэглэл, HTTP/HTTPS хичээлийн холбоос хадгална. Тэмдэглэлийг засаж, устгаж болно. Алхам устгасан ч бичсэн тэмдэглэл хадгалагдана.
- Нүүрт өнөөдрийн ажил, дадал, дараагийн roadmap алхам, бодит долоо хоногийн жижиг амжилт болон өөртөө зурвас харагдана.
- Дадал, чиглэл тус бүрт цаг/өдрүүд сонгож сануулга асаана. Өглөө, оройн дулаан үг тусдаа цагтай, унтрааж болно.
- Хөгжилтэй, эрчтэй, тайван, богино өнгө аяс сонгоно. «Яагаад эхэлсэн бэ?» шалтгааныг хадгалж, зарим өдөр өөрийн үгээр нь сануулна.
- Өөртөө ирээдүйн зурвас бичиж, ирэх цагийг сонгоно. Хугацаа нь болохоос өмнө унших товч идэвхгүй, мэдэгдэлд хувийн агуулга орохгүй.
- Ажил, дадал, roadmap алхам дуусахад богино confetti, баяр хүргэлт гарна. Нэг зүйлээ буцааж дарахад animation давтаж тоглохгүй; тохиргооноос унтраана. Системийн reduced-motion сонголтыг хүндэтгэнэ.
- XP болон түвшин байхгүй.

## Веб мэдэгдлийн бодит хязгаар

Энэ нь нэмэлт сервергүй GitHub Pages веб апп. **Хуудас нээлттэй үед** цагийн сануулга шалгана.
Браузер хаалттай, утас унтсан, таб түр зогссон үед сануулга яг цагтаа хүрэх баталгаа байхгүй.
Хаалттай вебд тогтмол push хүргэх үйлчилгээ энэ хувилбарт ороогүй.

HTTPS эсвэл localhost орчинд, дэмждэг браузерт мэдэгдлийн зөвшөөрлийг хэрэглэгч өөрөө өгнө.
API тайлбар: [MDN Notifications](https://developer.mozilla.org/en-US/docs/Web/API/Notifications_API/Using_the_Notifications_API),
[showNotification](https://developer.mozilla.org/en-US/docs/Web/API/ServiceWorkerRegistration/showNotification).
Дэмжлэггүй/зөвшөөрөлгүй бол апп дотор сануулна. Notification action-ууд браузераас хамаарна.
Харагдсан дадлын мэдэгдлийн «Хийлээ» үйлдэл нь аппыг нээхгүйгээр локал event хадгалж,
дараагийн идэвхтэй табд idempotent байдлаар хэрэгжинэ. Cloud хадгалалт амжилттай болох хүртэл event устахгүй.
«10 минутын дараа» нь мөн нээлттэй/дахин нээгдсэн хуудсанд хэрэгжинэ.

## Жишээ ба бүртгэл

Үндсэн `lib/main.dart` нь хэрэглэгчийн бүртгэлтэй апп.
`lib/example_main.dart` нь ижил дэлгэцүүдийг ашигладаг, тусдаа жишээ сешн.
Жишээний өөрчлөлт зөвхөн тухайн браузерын `my_arc_example_state_v3` түлхүүрт хадгалагдана.
Жинхэнэ хэрэглэгчийн өгөгдөлтэй холилдохгүй, хуучин legacy өгөгдөл импортлохгүй.
Жишээний дээр «← Жишээнээс гарах» товч бий.
Нэвтрэх дэлгэцийн «Бүтээгчийн хуудсыг жишээ болгон үзэх» товч нь апп дотроо жишээг шууд нээнэ.
Иймээс `flutter run -d chrome` үед тусдаа `/example/` build ажиллуулах шаардлагагүй.
Жишээнээс гарахад хийсэн өөрчлөлтөө хадгалаад нэвтрэх дэлгэц рүү буцна.

## Ажиллуулах

```powershell
cd "C:\Users\Acer\OneDrive\Desktop\myARC\my-arc-main\my_arc"
flutter pub get
flutter run -d chrome --web-port 3300
```

Бүртгэлгүйгээр жишээг локалаар шууд үзэх:

```powershell
flutter run -d chrome --web-port 3301 -t lib/example_main.dart --dart-define=APP_HOME_URL=http://localhost:3300/
```

## Нийтлэх

Одоогийн QR нь `/my-arc/` хаяг руу орно. Repository нэрийг `my-arc` хэвээр хадгална.
Хоёр веб build-ийг локалаар бэлдээд нэг хаягаар турших:

```powershell
cd my_arc
flutter build web --release --no-wasm-dry-run --base-href /my-arc/
flutter build web --release --no-wasm-dry-run -t lib/example_main.dart --output build/example-web --base-href /my-arc/example/
New-Item -ItemType Directory -Path build/web/example -Force
Get-ChildItem -LiteralPath build/example-web -Force | Copy-Item -Destination build/web/example -Recurse -Force
cd ..
node scripts/serve-web.cjs
```

Нээх: `http://127.0.0.1:3302/my-arc/example/`. Гарах товч нь энэ серверийн үндсэн апп руу буцна.

GitHub workflow нь үндсэн апп болон `/my-arc/example/` жишээг хоёуланг **одоогийн кодоос** build хийнэ.
Хуучин commit-оос дахин XP-тэй жишээ build хийх алхам арилсан.
Шинэ ZIP-ийг задлаад эх код болон `.github`-ийг байгаа repo дээрээ шинэчилнэ. `.git` түүхээ устгах хэрэггүй.

```powershell
cd my_arc
flutter analyze
flutter test
node --test test/notification-worker.test.cjs
```
