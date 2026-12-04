import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_arc/screens/direction_screen.dart';
import 'package:my_arc/screens/letters_screen.dart';
import 'package:my_arc/state/app_state.dart';

void main(){
  for(final width in [360.0,1280.0]){
    testWidgets('a personal roadmap and learning note at $width', (tester) async {
      tester.view.physicalSize=Size(width,1000);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final state=AppState.fresh(profileName:'Т')..addSkill('Гитар');
      final id=state.skills.single.id;addTearDown(state.dispose);
      await tester.pumpWidget(MaterialApp(home:AppScope(state:state,child:DirectionScreen(skillId:id))));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Эхний алхмаа нэмэх'));
      await tester.tap(find.text('Эхний алхмаа нэмэх'));await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField),'Аккорд сурах');
      await tester.tap(find.text('Хадгалах'));await tester.pumpAndSettle();
      expect(state.roadmapFor(id).single.title,'Аккорд сурах');
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));await tester.pumpAndSettle();
      expect(state.skills.single.progress,100);
      await tester.tap(find.byTooltip('Алхмын үйлдэл'));await tester.pumpAndSettle();
      await tester.tap(find.text('Сурсан зүйлээ бичих').last);await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first,'Өнөөдөр эхний аккордоо сурлаа');
      await tester.enterText(find.byType(TextFormField).last,'https://example.com/lesson');
      await tester.tap(find.text('Хадгалах'));await tester.pumpAndSettle();
      expect(state.notesFor(id).single.text,'Өнөөдөр эхний аккордоо сурлаа');
      expect(find.textContaining('XP'),findsNothing);
      expect(find.textContaining('Түвшин'),findsNothing);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('letter UI hides the content until the scheduled time and opening', (tester) async {
    var clock=DateTime(2026,12,4,9);
    final state=AppState.fresh(profileName:'Т',clock:()=>clock);
    addTearDown(state.dispose);
    state.saveLetter('Нууц дулаан үгс',clock.add(const Duration(minutes:1)));
    await tester.pumpWidget(MaterialApp(home:AppScope(state:state,child:const LettersScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Нууц дулаан үгс'),findsNothing);
    clock=clock.add(const Duration(minutes:1));
    await tester.pump(const Duration(seconds:16));await tester.pumpAndSettle();
    expect(find.text('Нууц дулаан үгс'),findsNothing);
    await tester.tap(find.text('Өөрөөсөө ирсэн зурвасыг нээх 💌'));await tester.pumpAndSettle();
    expect(find.text('Нууц дулаан үгс'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
