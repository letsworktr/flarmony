// An events.log line in words, the second half: a stop, the guard, what shows by itself (Events.swift guardAndRuns). Part
// of event_words.dart (no source file over 700 lines).
part of 'event_words.dart';

/// Stops, guards, waits and the rest (3.0.3: every event Flarmony writes has words; a contract test checks it).
EventLook? guardAndRuns(String ev, String Function(String) v) {
  String dur(String k) => fmtDur(int.tryParse(v(k)) ?? 0);
  switch (ev) {
    case 'HALT':
      // what still goes is said (3.0.147): runs left to end, and those that did not stop at once
      final left = v('left').isEmpty ? '' : L('; henüz durmayan: ${v('left')}', '; not stopped yet: ${v('left')}');
      if (v('via') == 'chat-dispatch') return ('stop.octagon.fill', L('sohbetten istediğin durdurma yapıldı$left', 'the stop you asked for in a chat is done$left'), Tone.bad);
      final keep = v('keep_running') == '1' ? L(' (süren çalışmalar biter)', ' (running ones end by themselves)') : left;
      return ('stop.octagon.fill', (v('via').startsWith('chat') ? L('sohbetten hepsini durdurdun', 'you stopped everything from a chat') : L('hepsini durdurdun', 'you stopped everything')) + keep, Tone.bad);
    case 'RESUME':
      return ('play.circle', L('yeniden başlattın', 'you resumed'), Tone.good);
    case 'GUARD-BLOCK':
      return ('hand.raised.fill', L('guard bir adımı engelledi (${v('task')}, ${v('tool')})', 'the guard blocked a step (${v('task')}, ${v('tool')})'), Tone.warn);
    case 'GUARD-MISSING': // M3
      return (
        'hand.raised.slash',
        L("${shownName(v('project'))}: Antigravity çalışması projeyi değiştirdi ama guard hiçbir adımı görmedi; agy'de yeni çalışma başlamaz",
            '${shownName(v('project'))}: an Antigravity run changed the project but the guard saw no step; no new run starts on agy'),
        Tone.bad
      );
    case 'GUARD-NOPARSER':
      return ('hand.raised.slash', L('guard çalışamadı: ne jq ne python3 var', 'the guard could not run: neither jq nor python3 is there'), Tone.bad);
    case 'SECRET-SCAN-FAILED': // 3.0.65
      return (
        'lock.trianglebadge.exclamationmark',
        L("${v('task')} commit'leri taranamadı; kuyruk durdu, sana soruldu", 'the commits of ${v('task')} could not be scanned; the queue stopped, you were asked'),
        Tone.bad
      );
    case 'SECRET-FOUND' when v('hits').contains('could-not-read'): // not read is not found (3.0.147)
      return ('lock.trianglebadge.exclamationmark', L("${v('task')} commit'leri okunamadı; kuyruk durdu, sana soruldu", 'the commits of ${v('task')} could not be read; the queue stopped, you were asked'), Tone.bad);
    case 'SECRET-FOUND':
      return ('key.fill', L("${v('task')} commit'lerinde anahtar ya da token görünüyor; sana soruldu", 'a key or token shows in the commits of ${v('task')}; you were asked'), Tone.bad);
    case 'ATTENTION' || 'ATTENTION-CLEARED':
      final a = AttentionItem(v('level'), v('kind'), v('project'), v('value'), '');
      return ev == 'ATTENTION'
          ? ('bell.badge', L('dikkat: ', 'attention: ') + a.short, v('level') == 'red' ? Tone.bad : Tone.warn)
          : ('bell.slash', L('düzeldi: ', 'resolved: ') + clearedText(a), Tone.off);
    case 'ASK-NEW':
      return (
        'questionmark.bubble',
        v('risk') == 'high'
            ? L('${v('q')} yüksek riskli; hemen sana gösterildi', '${v('q')} is high-risk; shown to you at once')
            : (v('held_until').isEmpty ? L('${v('q')} geldi', '${v('q')} came') : L('${v('q')} soru saatini bekliyor', '${v('q')} waits for the question time')),
        Tone.calm
      );
    case 'DEPLOY-VERIFIED':
      // 3.0.57: the release's own check of the work it found running and of the app; 3.0.64: and how the tasks of those
      // runs ended (tasks=<id>:<status>,…; none before 3.0.64)
      final notDone = int.tryParse(v('tasks_not_done')) ?? 0;
      final fine = v('ended_failed') == '0' && v('still_running') == '0' && (v('app') == 'yes' || v('app') == '-' || v('app') == '') && notDone == 0;
      final tasks = notDone > 0 ? L('; $notDone görev bitmedi (${v('tasks')})', '; $notDone tasks did not finish (${v('tasks')})') : '';
      return (
        fine ? 'checkmark.seal' : 'exclamationmark.triangle',
        L('${v('version')} sürümü kontrol edildi: süren ${v('running')} çalışmadan ${v('ended_ok')} sorunsuz bitti, uygulama: ${v('app')}',
                'release ${v('version')} checked: ${v('ended_ok')} of ${v('running')} running runs ended fine, app: ${v('app')}') +
            tasks,
        fine ? Tone.good : Tone.warn
      );
    case 'RANGES-RETRY': // 3.0.56: git failed while the old tasks' commits were looked up
      return (
        'arrow.clockwise',
        L("${shownName(v('project'))}: ${v('unknown')} eski görevin commit'leri bulunamadı (git hata verdi); bir saat sonra yeniden (${v('try')}/5)",
            "${shownName(v('project'))}: the commits of ${v('unknown')} old tasks were not found (git failed); again in an hour (${v('try')}/5)"),
        Tone.warn
      );
    case 'DIGEST': // 3.0.56: the scheduled digest, with what it listed
      return (
        'newspaper',
        L('sabah özeti hazırlandı: ${v('listed')} soru listelendi', 'the morning digest was made: ${v('listed')} questions listed'),
        v('missing') == '0' || v('missing').isEmpty ? Tone.calm : Tone.warn
      );
    case 'ASK-SHOWN':
      return ('questionmark.bubble.fill', L('${v('q')} sana gösterildi', '${v('q')} shown to you'), Tone.mine);
    case 'QUEUE-CAP':
      return ('calendar.badge.exclamationmark', L('bugünün görev sınırı doldu (${v('today')}/${v('cap')})', "today's task limit reached (${v('today')}/${v('cap')})"), Tone.calm);
    case 'QUEUE-MOVED':
      return ('arrow.up.arrow.down', L('${v('task')} görevinin sırası değişti', 'the place of ${v('task')} changed'), Tone.mine);
    case 'REVIEW-OUTCOME':
      return v('result') == 'accepted'
          ? ('hand.thumbsup', L('reviewer ${v('task')} görevini kabul etti', 'the reviewer accepted ${v('task')}'), Tone.good)
          : ('hand.thumbsdown', L('reviewer ${v('task')} görevini kabul etmedi', 'the reviewer did not accept ${v('task')}'), Tone.warn);
    case 'REASON-MISSING':
      return ('text.badge.xmark', L('reviewer ${v('task')} için gerekçe yazmadı', 'the reviewer wrote no reason for ${v('task')}'), Tone.warn);
    case 'NET-DOWN':
      return ('wifi.slash', L("Claude'a ulaşılamıyor (internet ya da DNS); işler ağ gelene kadar bekliyor", 'Claude cannot be reached (internet or DNS); the work waits for the network'), Tone.warn);
    case 'NET-UP':
      return ('wifi', L('ağ geri geldi; işler sürüyor (${dur('after')} sonra)', 'the network is back; the work goes on (after ${dur('after')})'), Tone.good);
    case 'RUN-DRY':
      return ('eye', L('deneme modu: ${v('task')} şimdi başlayacaktı', 'trial mode: ${v('task')} would start now'), Tone.calm);
    case 'RUN-FAILED':
      return ('exclamationmark.triangle.fill', L('çalışma başlayamadı (${v('reason')})', 'the run could not start (${v('reason')})'), Tone.bad);
    case 'RUN-LOST':
      return ('questionmark.circle', L('çalışmanın süreci kayboldu (Mac yeniden başlamış olabilir)', "the run's process was lost (the Mac may have restarted)"), Tone.warn);
    case 'WAIT-PARKED':
      return ('parkingsign', L('ağır adım beklemesi park edildi: ${v('step')}', 'heavy step wait parked: ${v('step')}'), Tone.calm);
    case 'WAIT-ABANDONED':
      return ('hourglass.bottomhalf.filled', L('ağır adım beklemesi bırakıldı: ${v('step')}', 'heavy step wait given up: ${v('step')}'), Tone.warn);
    case 'TAKEOVER-ABORT':
      return ('arrow.triangle.branch', L('eski kurulumdan devralma yarıda bırakıldı', 'taking over from the old install was left half done'), Tone.bad);
    case 'RESIDENT-EXTEND':
      return ('clock.arrow.circlepath', L('açık kalma süresi uzatıldı: ${v('what')}', 'time to stay on extended: ${v('what')}'), Tone.off);
    case 'RESIDENT-OVERDUE':
      return ('clock.badge.exclamationmark', L('açık kalma süresi geçti: ${v('what')}', 'time to stay on is past: ${v('what')}'), Tone.warn);
    case 'REVIEWER-FIRE-FAILED':
      return ('paperplane.circle', L('reviewer başlatılamadı', 'the reviewer could not be started'), Tone.warn);
    case 'REVIEWER-FIRE-SETUP':
      return ('paperplane', L("reviewer'ı hemen başlatma ayarlandı", 'instant reviewer start set up'), Tone.off);
    case 'SESSION-END':
      return ('terminal', L('Terminal oturumu bitti', 'Terminal session ended'), Tone.off);
    case 'SESSION-OPEN-FAILED':
      return ('terminal', L('Terminal oturumu açılamadı', 'Terminal session could not open'), Tone.warn);
    case 'SESSION-REQUEST':
      return ('terminal', L('Terminal oturumu için istek: ${v('action')}', 'request for the Terminal session: ${v('action')}'), Tone.mine);
    case 'SLEPT':
      return ('moon.zzz', L('Mac ${dur('for')} uyudu', 'the Mac slept ${dur('for')}'), Tone.off);
    case 'LOG-ROTATED':
      return ('archivebox', L("olay kaydı küçültüldü (eskiler events.log.old'da)", 'event log trimmed (the old ones are in events.log.old)'), Tone.off);
    case 'LOG-RECOVERED':
      return ('arrow.uturn.backward', L('yarım kalan log dönüşünün satırları geri eklendi', "a broken log rotation's lines were put back"), Tone.calm);
    case 'MIGRATED' || 'MIGRATE-FINISHED':
      return ('arrow.right.circle', L('Flarmony ${v('version')} ayarlarını taşıdı', 'Flarmony ${v('version')} moved its settings'), Tone.off);
    case 'AGENTS-INSTALLED':
      return ('wrench.and.screwdriver', L('Mac kontrolleri kuruldu', 'Mac checks installed'), Tone.off);
    case 'PROJECT-RM':
      return ('minus.circle', L('proje çıkarıldı', 'project removed'), Tone.off);
    case 'PROJECT-ARGS':
      return ('slider.horizontal.3', L('projenin çalışma ayarları değişti', "the project's run settings changed"), Tone.off);
    case 'PREVIEW-REFUSED' || 'SELFTEST-REFUSED':
      return ('hand.raised', L('geçersiz bir istek reddedildi', 'an invalid request was refused'), Tone.warn);
    case 'PREVIEW-TIMEOUT':
      return ('timer', L('önizleme süresi doldu; kapatıldı', "the preview's time is up; closed"), Tone.off);
    // the nightly push and its CI run (3.0.60)
    case 'CI-SET':
      return ('gearshape.2', v('cleared') == '1' ? L('CI kaydı silindi', 'CI record removed') : L('CI kaydı: ${v('repo')}', 'CI record: ${v('repo')}'), Tone.mine);
    case 'CI-ALLOW':
      return ('checkmark.shield', L("${v('sha')} commit'ine kadar anahtar uyarısını yanlış alarm saydın", 'you counted the key warning up to ${v('sha')} as a false alarm'), Tone.mine);
    case 'CI-PUSH-START':
      return ('arrow.up.circle', L("gece push'u başladı (${v('sha')})", 'night push started (${v('sha')})'), Tone.calm);
    case 'CI-PUSHED':
      return ('arrow.up.circle.fill', L("${v('sha')} GitHub'a gönderildi", '${v('sha')} pushed to GitHub'), Tone.good);
    case 'CI-PUSH-FAILED':
      return ('exclamationmark.arrow.triangle.2.circlepath', L('push olmadı (${v('reason')})', 'push failed (${v('reason')})'), Tone.warn);
    case 'CI-PUSH-TIMEOUT':
      return ('timer', L('push ${dur('took')} sürdü; durduruldu', 'the push took ${dur('took')}; stopped'), Tone.warn);
    case 'CI-PUSH-SKIPPED':
      return ('arrow.up.circle', L('bu gece push yok (${v('reason')})', 'no push tonight (${v('reason')})'), Tone.off);
    case 'CI-PUSH-HELD':
      return ('key.fill', L("push durdu: gidecek commit'lerde anahtar biçimi; sana soruldu", 'push held: a key shows in the commits to send; you were asked'), Tone.bad);
    case 'CI-PASS':
      return ('checkmark.seal.fill', L('CI geçti (${v('sha')})', 'CI passed (${v('sha')})'), Tone.good);
    case 'CI-FAIL':
      return ('xmark.seal.fill', L('CI kırmızı (${v('sha')}); reviewer düzeltecek', 'CI failed (${v('sha')}); the reviewer is to fix it'), Tone.bad);
    case 'CI-NOWORKFLOW':
      return ('doc.badge.gearshape', L('${v('sha')} push edildi; workflow yok, CI setup bekleniyor', '${v('sha')} pushed; no workflow yet, waiting for CI setup'), Tone.off);
    case 'CI-NORUN':
      return ('questionmark.circle', L('${v('sha')} için CI koşusu gelmedi', 'no CI run came for ${v('sha')}'), Tone.warn);
    case 'CI-CHECK-FAILED':
      return ('questionmark.circle', L('CI sonucu okunamadı (gh)', 'could not read the CI result (gh)'), Tone.warn);
  }
  return null;
}

/// A resolved alert: the log does not keep what it was about, so the kinds whose words name a question, a task or a
/// number get words without one (3.0.147: "resolved: who decided ?").
String clearedText(AttentionItem i) {
  final p = i.project.isEmpty ? '' : '${shownName(i.project)}: ';
  return switch (i.code) {
    'asks' || 'asksheld' => L('sorular cevaplandı', 'the questions were answered'),
    'untracked' => p + L('cevabın kimin olduğu belli oldu', 'whose answer it is was settled'),
    'heldstuck' || 'stuck' => p + L('sıra yeniden ilerliyor', 'the queue goes on'),
    'tasksfail' => p + L('üst üste yarım kalan görev yok', 'no tasks unfinished in a row'),
    'resident' => p + L('açık bırakılan kapandı', 'what was left on is off'),
    'health' => L('kontrol iyi', 'the check is fine'),
    'quota5' || 'quota7' => L('limit açıldı', 'the limit opened'),
    _ => i.short,
  };
}
