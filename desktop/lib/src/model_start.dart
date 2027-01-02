// What "Start now" says (ModelActions.swift runNowText): the answer of `dispatch --now` in words; pure functions, the
// tests read flarmony's output. Part of model.dart (no source file over 700 lines).
part of 'model.dart';

(String, bool) startNowText(String name, String out) {
  if (out.contains('LAUNCHED')) return (L('${shownName(name)}: arka planda başladı.', '${shownName(name)}: started in the background.'), false);
  if (out.contains('reason=held')) return (heldText(name, out), false); // 3.0.59: before IDLE, which it also says
  // 3.0.107: an IDLE with a reason has work queued; only a bare IDLE has none
  if (out.contains('reason=depends')) return (dependsText(name, out), false);
  if (out.contains('reason=writing')) {
    return (L('${shownName(name)}: reviewer sıradaki görevi yazıyor; bitince başlar.', '${shownName(name)}: the reviewer is writing the next task; it starts when that is done.'), false);
  }
  if (out.contains('reason=cap')) {
    return (L('${shownName(name)}: bugünkü görev sınırı doldu; sıradaki görevler yarın başlar.', "${shownName(name)}: today's task cap is used up; the next tasks start tomorrow."), false);
  }
  if (out.contains('IDLE') && !out.contains('reason=')) {
    // 3.0.125: the local reviewer had something to do (a message, a finished task): started, running, or held
    final r = _field(out.trim(), 'reviewer'), m = _field(out.trim(), 'msg');
    final about = m.isEmpty ? '' : ' ($m)';
    if (r == 'started') {
      return (L('${shownName(name)}: sırada görev yok; reviewer şimdi başladı$about, görevleri o yazacak.', '${shownName(name)}: no task queued; the reviewer started now$about and will write the tasks.'), false);
    }
    if (r == 'busy') {
      return (L('${shownName(name)}: sırada görev yok; reviewer çalışıyor$about, görevleri o yazacak.', '${shownName(name)}: no task queued; the reviewer is running$about and will write the tasks.'), false);
    }
    if (r == 'next') {
      return (
        L('${shownName(name)}: sırada görev yok; reviewer şu an başlatılamadı (limit, ağ ya da durdurma), engel kalkınca başlar$about.',
            '${shownName(name)}: no task queued; the reviewer could not start now (a limit, the network or a halt) and starts when that clears$about.'),
        false
      );
    }
    return (L('${shownName(name)}: sırada iş yok; reviewer iş verince kendiliğinden başlar.', '${shownName(name)}: no work queued; it starts by itself when the reviewer gives work.'), false);
  }
  if (out.contains('already going')) return (L('${shownName(name)}: zaten bir çalışma sürüyor.', '${shownName(name)}: a run is already going.'), false);
  if (out.contains('not headless')) {
    return (L('${shownName(name)}: arka planda çalışmıyor (çalışma biçimi başka).', '${shownName(name)}: it does not run in the background (another way of running).'), true);
  }
  if (out.contains('budget')) return (budgetText(name, out), false);
  if (out.contains('reason=secret')) {
    return (
      L("${shownName(name)}: son görevin commit'inde gizli bilgi bulundu; soruyu cevaplayınca sıra devam eder.",
          "${shownName(name)}: a secret was found in the last task's commit; the queue goes on when you answer the question."),
      false
    );
  }
  if (out.contains('reason=share')) {
    return (L('${shownName(name)}: haftalık pay sınırına geldi; yalnız öncelikli görevler başlar.', '${shownName(name)}: it reached its weekly share; only priority tasks start.'), false);
  }
  if (out.contains('reason=night')) return (L('${shownName(name)}: görev gece çalışacak diye işaretli.', '${shownName(name)}: the task is marked to run at night.'), false);
  if (out.contains('reason=gate result=fail')) {
    return (L("${shownName(name)}: son görevin testleri geçmedi; sıra, reviewer'ın düzeltme görevini bekliyor.", "${shownName(name)}: the last task's tests failed; the queue waits for the reviewer's fix."), false);
  }
  if (out.contains('reason=log')) return (L('${shownName(name)}: olay kaydı okunamıyor; bugünkü görevler sayılamadığı için yenisi başlamaz.', "${shownName(name)}: the event log cannot be read; today's tasks cannot be counted, so no new one starts."), true);
  if (out.contains('reason=gate')) return (L('${shownName(name)}: önce son görevin testleri çalışıyor.', "${shownName(name)}: the last task's tests run first."), false);
  if (out.contains('reason=dryrun')) {
    return (L('${shownName(name)}: deneme modunda; görev başlamadı, yalnız kaydedildi.', '${shownName(name)}: in trial mode; the task did not start, it was only recorded.'), false);
  }
  if (out.contains('reason=hours')) return (L('${shownName(name)}: çalışma saatleri dışında.', '${shownName(name)}: outside its working hours.'), false);
  if (out.contains('reason=settings')) return (L('${shownName(name)}: ayar dosyası okunamıyor; okunana kadar görev başlamaz.', '${shownName(name)}: its settings cannot be read; no task starts until they can.'), true);
  if (out.contains('reason=halt')) return (L('${shownName(name)}: her şey durduruldu; önce devam et.', '${shownName(name)}: everything is stopped; resume first.'), false);
  if (out.contains('HOLD')) return (L('${shownName(name)}: görev yerleri dolu; sıra gelince başlar.', '${shownName(name)}: all task slots are taken; it starts when its turn comes.'), false);
  if (out.contains('flarmony:')) return (out.replaceAll('flarmony: ', ''), true);
  return (out, false);
}

String _field(String out, String k) {
  for (final w in out.split(' ')) {
    if (w.startsWith('$k=')) return w.substring(k.length + 1);
  }
  return '';
}

/// "p: PAUSED reason=budget-stop by=owner interval=60": the owner's New tasks setting, or the pilot (3.0.147: it was
/// "waiting for the Claude limit" with no limit in it).
String budgetText(String name, String out) {
  final mode = budgetName(out.contains('budget-tight') ? 'tight' : 'stop');
  return _field(out, 'by') == 'pilot'
      ? L('${shownName(name)}: pilot limit dolmasın diye yeni görevleri bekletiyor ($mode).', '${shownName(name)}: the pilot holds new tasks so that the limit does not run out ($mode).')
      : L('${shownName(name)}: "Yeni görevler" ayarın bekletiyor ($mode).', '${shownName(name)}: your "New tasks" setting holds it ($mode).');
}

/// "p: IDLE reason=held after=L84 interval=60 reviewer=fired": the queue waits for the reviewer to look at the last
/// task, and "Şimdi başlat" started the reviewer (3.0.59).
String heldText(String name, String out) {
  final after = _field(out, 'after');
  final task = after.isEmpty ? L('son görev', 'the last task') : after;
  final head = L("${shownName(name)}: $task yarım kaldı; sıradaki görevler reviewer'ın ona bakmasını bekliyor.",
      '${shownName(name)}: $task was left unfinished; the next tasks wait for the reviewer to look at it.');
  switch (_field(out, 'reviewer')) {
    case 'fired':
      return head + L(" Reviewer'ı şimdi başlattım; bakınca sıra kendiliğinden devam eder.", ' I started the reviewer now; the queue goes on by itself once it has looked.');
    case 'busy':
      return head + L(' Reviewer şu an çalışıyor; bitince sıra devam eder.', ' The reviewer is running now; the queue goes on when it ends.');
    case 'next':
      return head +
          L(' Reviewer şu an başlatılamadı (limit, ağ ya da durdurma); engel kalkınca başlar.', ' The reviewer could not start now (a limit, the network or a halt); it starts when that clears.');
    default:
      return head + L(' Reviewer bir sonraki turunda bakar.', ' The reviewer looks in its next run.');
  }
}

/// "p: IDLE reason=depends on=G167 file=50_G169.md stuck=1 interval=15 reviewer=fired" (3.0.107).
String dependsText(String name, String out) {
  final o = _field(out, 'on');
  final on = o.isEmpty ? L('başka bir görev', 'another task') : o.replaceAll(',', ', ');
  if (_field(out, 'stuck') != '1') {
    return L('${shownName(name)}: sıradaki görevler $on görevini bekliyor; o bitince başlar.', '${shownName(name)}: the next tasks wait for $on; they start when it is done.');
  }
  final head = L('${shownName(name)}: sıradaki görevler $on görevini bekliyor; o görev bitmiş sayılmıyor ve kendiliğinden bitmeyecek.',
      '${shownName(name)}: the next tasks wait for $on; it does not count as done and will not get done by itself.');
  switch (_field(out, 'reviewer')) {
    case 'fired':
      return head + L(" Reviewer'ı şimdi başlattım; sırayı o düzeltir.", ' I started the reviewer now; it settles the queue.');
    case 'busy':
      return head + L(' Reviewer şu an çalışıyor; sırayı o düzeltir.', ' The reviewer is running now; it settles the queue.');
    case 'next':
      return head +
          L(' Reviewer şu an başlatılamadı (limit, ağ ya da durdurma); engel kalkınca başlar.', ' The reviewer could not start now (a limit, the network or a halt); it starts when that clears.');
    default:
      return head + L(' Reviewer bir sonraki turunda sırayı düzeltir.', ' The reviewer settles the queue in its next run.');
  }
}
