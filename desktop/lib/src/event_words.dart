// An events.log line in words (macapp/Sources/Events.swift `HumanEvent`): "RUN-END project=qrdump run=… rc=0 took=749"
// → "çalışma başarıyla bitti (12 dk)". 3.0.3: every event Flarmony writes has words here; test/run_tests.sh finds each
// event in the code and looks for its case below, and the contract test turns each into words (never the raw line).
import 'records.dart';
import 'words.dart';

part 'event_words_guard.dart';

typedef EventLook = (String icon, String text, Tone tone);

class HumanEvent {
  const HumanEvent({required this.id, required this.time, required this.project, required this.icon, required this.text, required this.raw, required this.tone});

  final int id;
  final String time;
  final String project;
  final String icon;
  final String text;
  final String raw;
  final Tone tone;

  static HumanEvent from(EventItem e) {
    final parts = e.text.split(' ').where((p) => p.isNotEmpty).toList();
    final ev = parts.isEmpty ? '' : parts.first;
    final kv = <String, String>{};
    for (final p in parts.skip(1)) {
      final i = p.indexOf('=');
      if (i >= 0) kv.putIfAbsent(p.substring(0, i), () => p.substring(i + 1)); // the event's own first: holder=[… step=…] comes after (3.0.147)
    }
    String v(String k) => kv[k] ?? '';
    final look = _main(ev, v, e.text) ?? upkeep(ev, v) ?? guardAndRuns(ev, v) ?? ('circle', e.text, Tone.off);
    return HumanEvent(id: e.id, time: e.time, project: v('project'), icon: look.$1, text: look.$2, raw: e.text, tone: look.$3);
  }

  /// The work: runs, tasks, the heavy steps, the reviewer, the queue, the questions, the tests, the audit.
  static EventLook? _main(String ev, String Function(String) v, String raw) {
    String took(String k) {
      final n = int.tryParse(v(k));
      return n == null ? '' : ' (${fmtDur(n)})';
    }

    // who gives a second opinion (3.0.99: SECOND-* name it; before, Codex)
    final secondBy = v('motor').isEmpty ? 'Codex' : motorLabel(v('motor'));
    const good = ['good', 'ok', 'bad'];
    switch (ev) {
      case 'RUN-START':
        final on = v('model').isEmpty ? '' : ' · ${v('model')}'; // the owner's (3.0.133) or the prompt's
        return ('play.fill', L('arka plan çalışması başladı$on', 'background run started$on'), Tone.good);
      case 'RUN-END':
        final r = runResult('rc=${v('rc')}');
        return (v('rc') == '0' ? 'stop.fill' : 'exclamationmark.triangle.fill', L('çalışma $r${took('took')}', 'run $r${took('took')}'), v('rc') == '0' ? Tone.off : Tone.warn);
      case 'RUN-INCOMPLETE':
        return ('exclamationmark.circle', L('${v('task')} çalışma bitince yarım kaldı', '${v('task')} was left unfinished when the run ended'), Tone.warn);
      case 'RUN-BACKOFF':
        return ('exclamationmark.octagon.fill', L('çalışma ${v('fails')} kez hemen düştü; yeniden denenmiyor', 'the run fell over at once ${v('fails')} times; not tried again'), Tone.bad);
      case 'TASK-START':
        return ('bolt.fill', L('${v('task')} görevine başladı', 'started ${v('task')}'), Tone.good);
      case 'TASK-REQUEUED':
        return ('arrow.uturn.backward.circle', L('${v('task')} kullanım limitine takıldı, iş yapmadan durdu; sıranın başına döndü', '${v('task')} hit the usage limit before doing anything; it went back to the front of the queue'), Tone.calm);
      case 'TASK-DONE':
        final done = v('status') == 'done';
        return (done ? 'checkmark.circle.fill' : 'exclamationmark.circle', L('${v('task')} ${done ? 'bitti' : 'yarım kaldı'}${took('took')}', '${v('task')} ${done ? 'done' : 'unfinished'}${took('took')}'), done ? Tone.good : Tone.warn);
      case 'ACQUIRED':
        return ('lock.fill', L('ağır adım başladı: ${v('step')} (${v('task')})', 'heavy step started: ${v('step')} (${v('task')})'), Tone.mine);
      case 'RELEASED':
        return ('lock.open', L('ağır adım bitti: ${v('step')}${took('held')}', 'heavy step done: ${v('step')}${took('held')}'), Tone.off);
      case 'WAIT-START' || 'WAITING':
        return ('hourglass', L('ağır adım için bekliyor: ${v('step')}', 'waiting for a heavy step: ${v('step')}'), Tone.calm);
      case 'WAIT-SLOT':
        return ('hourglass', L('görev için boş yer bekliyor', 'waiting for a free task slot'), Tone.calm);
      case 'STALE-TAKEN':
        return ('lock.rotation', L('yenilenmeyen ağır adımı devraldı: ${v('step')}', 'took over a heavy step that stopped renewing: ${v('step')}'), Tone.warn);
      case 'OVERDUE':
        return ('clock.badge.exclamationmark', L('ağır adım süresini aştı: ${v('step')}', 'heavy step went past its time: ${v('step')}'), Tone.warn);
      case 'REVIEWER-START':
        return ('sparkles', L('reviewer turu başladı', 'reviewer run started'), Tone.calm);
      case 'REVIEWER-END':
        return ('sparkles', L('reviewer turu bitti', 'reviewer run ended'), Tone.off);
      case 'REVIEWER-FIRED' || 'REVIEWER-AUTO':
        return ('paperplane', L('reviewer çağrıldı', 'the reviewer was called'), Tone.calm);
      case 'PROMPT-PROMOTED':
        return ('arrow.up.doc', L('sıradaki görev hazırlandı', 'next task readied'), Tone.off);
      case 'QUEUE-HELD':
        final secret = v('reason') == 'secret';
        return (
          secret ? 'key.fill' : 'pause.circle',
          secret
              ? L("sıra durdu: ${v('after')} commit'inde gizli bilgi; ${v('q')} cevabını bekliyor", 'queue stopped: a secret in the commit of ${v('after')}; waiting for the answer to ${v('q')}')
              : L("sıra durdu: ${v('after')} yarım kaldı, reviewer bekleniyor", 'queue stopped: ${v('after')} unfinished, waiting for the reviewer'),
          secret ? Tone.bad : Tone.warn
        );
      case 'QUEUE-RELEASED':
        return ('play.circle', L('sıra yeniden açıldı (${v('q')} cevaplandı)', 'queue open again (${v('q')} answered)'), Tone.good);
      case 'QUEUE-WAIT':
        return ('hourglass', L('sıradaki görev ${v('on')} bitmeden başlayamaz', 'the next task cannot start before ${v('on')} ends'), Tone.calm);
      case 'USAGE-LIMIT':
        final t = switch (v('motor')) {
          'codex' => L("Codex limiti doldu; yalnız Codex'teki işler bekliyor", 'The Codex limit is used up; only the work on Codex waits'),
          'agy' => L("Antigravity'nin haftalık limiti doldu; yalnız agy'deki işler bekliyor", "Antigravity's weekly limit is used up; only the work on agy waits"),
          _ => L('Claude limiti doldu', 'The Claude limit is used up'),
        };
        return ('hourglass', t, Tone.warn);
      case 'USAGE-LIMIT-CLEARED':
        return ('hourglass', L('limit beklemesi kaldırıldı', 'limit wait cleared'), Tone.off);
      case 'QUOTA-FAILED':
        return ('key', L('Claude limitleri okunamadı: ${quotaErrorText(v('reason'))}', 'Could not read the Claude limits: ${quotaErrorText(v('reason'))}'), Tone.warn);
      case 'QUOTA-OK':
        return ('gauge', L('Claude limitleri yeniden okunuyor', 'The Claude limits are read again'), Tone.off);
      case 'MSG-ADDED':
        return ('bubble.left', L("reviewer'a mesaj yazdın (${v('id')})", 'you wrote to the reviewer (${v('id')})'), Tone.mine);
      case 'MSG-REPLIED':
        return ('bubble.right', L('reviewer mesajını cevapladı (${v('id')})', 'the reviewer answered your message (${v('id')})'), Tone.off);
      case 'MSG-REPLY-MISSING':
        return (
          'exclamationmark.bubble',
          v('action') == 'retry'
              ? L('${v('id')}: reviewer cevabı yazamadı; yeniden başlatılıyor', '${v('id')}: the reviewer did not write its answer; it starts again')
              : L('${v('id')}: reviewer ikinci kez de cevap yazamadı', '${v('id')}: the reviewer did not write its answer the second time either'),
          Tone.warn
        );
      case 'ASK-ANSWERED':
        return switch (v('via')) {
          'default' => ('checkmark.bubble', L('${v('q')} cevap gelmediği için varsayılanla cevaplandı', '${v('q')} answered with the default since no answer came'), Tone.calm),
          'chat' => ('checkmark.bubble', L('${v('q')} sorusunu sohbetten cevapladın', 'you answered ${v('q')} in a chat'), Tone.mine),
          'message' => ('checkmark.bubble', L('${v('q')}: ${v('m')} mesajındaki kararın kaydedildi', '${v('q')}: your decision in message ${v('m')} was recorded'), Tone.mine),
          'drill' => ('checkmark.bubble', L('${v('q')} tatbikatta senin yerine cevaplandı', '${v('q')} answered for you in a drill'), Tone.calm),
          _ => ('checkmark.bubble', L('${v('q')} sorusunu cevapladın', 'you answered ${v('q')}'), Tone.mine),
        };
      case 'ASK-ADDED':
        return ('questionmark.bubble', L('Flarmony sana soru sordu (${v('q')})', 'Flarmony asked you a question (${v('q')})'), Tone.mine);
      case 'ASK-ANSWER-UNTRACKED':
        return (
          'person.crop.circle.badge.questionmark',
          L("${v('q')} sorusuna senden gelmeyen bir cevap yazıldı; reviewer'a verilmedi", 'an answer that did not come from you was written to ${v('q')}; it was not given to the reviewer'),
          Tone.warn
        );
      case 'ASK-ANSWER-RESTORED': // 3.0.148
        return ('checkmark.bubble', L("${v('q')}: dosyadan silinen cevabın geri kondu", '${v('q')}: your answer, gone from the file, was put back'), Tone.warn);
      case 'ASK-ANSWER-CONFIRMED': // 3.0.131: "who decided?" — the owner
        return ('checkmark.bubble', L("${v('q')}: kararı senin verdiğini söyledin", '${v('q')}: you said the decision was yours'), Tone.mine);
      case 'ASK-REOPENED': // … or the tool: the question is open again
        return ('arrow.uturn.backward.circle', L("${v('q')}: kararı sen vermemiştin, soru yeniden açıldı", '${v('q')}: the decision was not yours, the question is open again'), Tone.mine);
      case 'ASK-UNCLEAR': // 3.0.140
        return ('questionmark.bubble', L("${v('q')}: cevabından seçimin anlaşılmadı, soru yeniden açıldı", '${v('q')}: your answer did not name a choice, the question is open again'), Tone.mine);
      case 'PILOT':
        final p = PilotInfo(mode: v('mode'), slots: int.tryParse(v('slots')) ?? 2, why: v('why'));
        return (
          'gauge.with.dots.needle.67percent',
          p.acting ? 'pilot: ${p.line}' : L('pilot: limitler rahat, normal', 'pilot: the limits are fine, normal'),
          v('mode') == 'normal' ? Tone.calm : Tone.warn
        );
      case 'PILOT-SET':
        return ('slider.horizontal.3', L('pilot ayarı: ', 'pilot setting: ') + raw.replaceAll('PILOT-SET ', ''), Tone.off);
      case 'GATE-START':
        return ('checklist', L('${v('task')} testleri başladı', 'tests of ${v('task')} started'), Tone.calm);
      case 'GATE-PASS':
        return ('checkmark.seal.fill', L('${v('task')} testleri geçti', 'tests of ${v('task')} passed'), Tone.good);
      case 'GATE-FAIL':
        return ('xmark.seal.fill', L("${v('task')} testleri geçmedi; sıra reviewer'ı bekliyor", 'tests of ${v('task')} failed; the queue waits for the reviewer'), Tone.bad);
      case 'GATE-WAIT':
        return ('hourglass', L('${v('task')} testleri sıra bekliyor', 'tests of ${v('task')} wait their turn'), Tone.calm);
      case 'GATE-RECORD-DELAYED':
        return (
          'clock.arrow.circlepath',
          L('${v('task')} testlerinin sonucu (${v('result')}) hemen kaydedilemedi; bir sonraki kontrol yazar',
              "the result of ${v('task')}'s tests (${v('result')}) could not be recorded at once; the next check writes it"),
          Tone.warn
        );
      case 'GATE-RECORD-LOST':
        return (
          'exclamationmark.triangle',
          L('${v('task')} testlerinin sonucu (${v('result')}) hiçbir yere yazılamadı; kapı süresi dolunca kendiliğinden kapanır',
              "the result of ${v('task')}'s tests (${v('result')}) could not be written anywhere; the gate closes itself when its time is up"),
          Tone.warn
        );
      case 'GATE-RECORDED':
        return ('checkmark.circle', L('${v('task')} testlerinin sonucu (${v('result')}) kaydedildi', "the result of ${v('task')}'s tests (${v('result')}) was recorded"), Tone.off);
      case 'GATE-BROKEN':
        return ('wrench.and.screwdriver', L('${v('task')} sonrası test komutu çalıştırılamadı', 'the test command after ${v('task')} could not run'), Tone.warn);
      case 'GATE-TIMEOUT':
        return ('timer', L('${v('task')} testleri ${fmtDur(int.tryParse(v('took')))} sürdü; durduruldu', 'tests of ${v('task')} took ${fmtDur(int.tryParse(v('took')))}; stopped'), Tone.warn);
      case 'GATE-SET':
        return ('checklist', L('test komutu değişti', 'test command changed'), Tone.off);
      case 'PROTECTED':
        final files = v('files').replaceAll('+', ', ');
        return ('lock.shield', L('${v('task')} korunan dosyaları değiştirdi: $files; sana soruldu', '${v('task')} changed protected files: $files; you were asked'), Tone.mine);
      case 'RUN-OVERDUE':
        return ('timer', L('çalışma ${fmtDur(int.tryParse(v('took')))} sürdü; durduruluyor', 'the run took ${fmtDur(int.tryParse(v('took')))}; it is being stopped'), Tone.warn);
      case 'RUN-STOP':
        if (v('what') == 'reviewer') return ('stop.circle', L('reviewer çalışması durduruldu', "the reviewer's turn was stopped"), Tone.off);
        // told to end; killed when it did not (3.0.147)
        return ('stop.circle', v('how') == 'killed' ? L('durmayan çalışma kapatıldı', 'the run that did not stop was ended') : L('çalışmaya dur denildi', 'the run was told to stop'), Tone.off);
      case 'RESIDENT-STOP' when v('rc') == 'blocked': // (3.0.148)
        return ('exclamationmark.triangle', L('süresi geçen ${v('what')} kapatılmadı: kapatma komutunu koruma durdurur; kapatmak sana kalıyor', '${v('what')} was not closed after its time: the guard stops its command; closing it is yours'), Tone.warn);
      case 'RESIDENT-STOP':
        if (v('rc').isNotEmpty) {
          // 3.0.146: its stop command failed; tried again every 10 minutes
          return ('exclamationmark.triangle', L('süresi geçen ${v('what')} kapatılamadı (kod ${v('rc')}); yeniden denenecek', '${v('what')} could not be closed after its time (code ${v('rc')}); it is tried again'), Tone.warn);
        }
        return ('stop.circle', L('süresi geçen ${v('what')} kapatıldı', '${v('what')} closed after its time'), Tone.warn);
      case 'SECTION-UPDATED':
        return ('doc.badge.gearshape', L("Flarmony kurallarını CLAUDE.md'de güncelledi", 'Flarmony updated its rules in CLAUDE.md'), Tone.off);
      case 'SECTION-SKIP' || 'SECTION-FAILED':
        return (
          'doc.badge.gearshape',
          L("Flarmony kurallarını CLAUDE.md'de güncelleyemedi (${v('reason')}); reviewer yapacak", 'Flarmony could not update its rules in CLAUDE.md (${v('reason')}); the reviewer will'),
          Tone.warn
        );
      case 'REVERT-ASKED':
        return ('arrow.uturn.backward', L('${v('task')} için geri alma istedin', 'you asked to revert ${v('task')}'), Tone.mine);
      case 'LESSON':
        return ('graduationcap', L('yeni ders kaydedildi', 'new lesson saved'), Tone.off);
      case 'MODE':
        return ('slider.horizontal.3', L('çalışma biçimi: ${modeName(v('mode')).toLowerCase()}', 'way of running: ${modeName(v('mode')).toLowerCase()}'), Tone.off);
      case 'BUDGET':
        return ('slider.horizontal.3', L('yeni görevler: ${budgetName(v('mode')).toLowerCase()}', 'new tasks: ${budgetName(v('mode')).toLowerCase()}'), Tone.off);
      case 'TICK':
        return ('arrow.triangle.2.circlepath', L('kontrol', 'check'), Tone.off);
      case 'SESSION-START' || 'SESSION-OPEN':
        return ('terminal', L('Terminal oturumu açıldı', 'Terminal session opened'), Tone.off);
      case 'SESSION-RESTART':
        return ('terminal', L('Terminal oturumu yenilendi', 'Terminal session restarted'), Tone.off);
      case 'SESSION-STOP':
        return ('terminal', L('Terminal oturumu kapatıldı', 'Terminal session closed'), Tone.off);
      case 'RESIDENT-ADD':
        return ('clock', L('açık bırakıldı: ${v('what')}', 'left on: ${v('what')}'), Tone.off);
      case 'RESIDENT-RM':
        return ('clock', L('kapatıldı: ${v('what')}', 'closed: ${v('what')}'), Tone.off);
      case 'LAUNCHD':
        return ('wrench.and.screwdriver', L('Mac kontrolü: ${v('action')}', 'Mac check: ${v('action')}'), Tone.off);
      case 'PROJECT-ADD':
        return ('plus.circle', L('proje eklendi', 'project added'), Tone.off);
      case 'PROJECT-NEW':
        return ('folder.badge.plus', L('yeni proje: klasörü açıldı, git başlatıldı', 'new project: its folder made, git started'), Tone.off);
      case 'PROJECT-SETUP':
        return ('wand.and.stars', L('proje kendiliğinden kuruluyor: reviewer birkaç dakika içinde sorularını sorar', 'the project is being set up: the reviewer asks its questions within minutes'), Tone.off);
      // 3.0.144: a folder macOS keeps from the background job; the questions' language; whether Claude's limits are read
      case 'FOLDER-REFUSED':
        return ('lock', L('macOS, arka plandaki işi projenin klasörüne sokmuyor; iş Flarmony açıkken sürer', "macOS keeps the background job out of the project's folder; the work goes on while Flarmony is open"), Tone.warn);
      case 'FOLDER-OPEN':
        return ('lock.open', L('arka plandaki iş projenin klasörüne yeniden girebiliyor', "the background job can open the project's folder again"), Tone.good);
      case 'LANGUAGE-SET':
        return ('slider.horizontal.3', v('lang') == 'Turkish' ? L('sorular ve cevaplar artık Türkçe', 'the questions and answers are in Turkish now') : L('sorular ve cevaplar artık İngilizce', 'the questions and answers are in English now'), Tone.mine);
      case 'QUOTA-SET':
        return ('gauge', v('on') == 'on' ? L('Claude limitleri okunuyor', "Claude's limits are read") : L('Claude limitleri okunmuyor', "Claude's limits are not read"), Tone.mine);
      case 'REVIEWER-LOCAL-START':
        return (
          'sparkles',
          (v('motor') == 'codex' ? L("reviewer turu bu Mac'te Codex'le başladı", 'reviewer run started on this Mac, on Codex') : L("reviewer turu bu Mac'te başladı", 'reviewer run started on this Mac')) +
              // 3.0.127: the turn of an hour it missed (the machine slept, something held it), not waited out to its minute
              (v('late') == '1' ? L(' (kaçırdığı saatin turu; dakikasını beklemedi)', ' (the turn of an hour it missed; it did not wait for its minute)') : ''),
          Tone.calm
        );
      case 'REVIEWER-LOCAL-END':
        if (v('rc') != '0' && v('rc') != '') {
          // 3.0.147: one that failed looked as any other
          final why = v('why').isEmpty ? L('kod ${v('rc')}', 'code ${v('rc')}') : v('why');
          return ('exclamationmark.triangle', L("Mac'teki reviewer turu yarıda kaldı ($why)", 'the reviewer run on the Mac broke off ($why)'), Tone.warn);
        }
        return ('sparkles', L("Mac'teki reviewer turu bitti${took('took')}", 'reviewer run on the Mac ended${took('took')}'), Tone.off);
      case 'REVIEWER-LOCAL-TIMEOUT':
        return ('timer', L("Mac'teki reviewer turu çok uzadı; durduruldu", 'reviewer run on the Mac took too long; stopped'), Tone.warn);
      case 'REVIEWER-LOCAL-FAILED':
        return ('exclamationmark.triangle.fill', L("Mac'teki reviewer başlayamadı", 'the reviewer on the Mac could not start'), Tone.warn);
      case 'REVIEWER-CLOUD-SKIPPED':
        return ('icloud.slash', L("buluttaki reviewer görevi atlandı (reviewer Mac'te)", 'the cloud reviewer task was skipped (the reviewer is on the Mac)'), Tone.off);
      case 'REVIEWER-SKIPPED': // 3.0.75
        final why = v('verdict').replaceAll('-', ' ');
        return ('moon.zzz', L("reviewer'a iş yoktu, oturum açılmadı ($why)", 'nothing for the reviewer, no session ($why)'), Tone.calm);
      case 'REVIEWER-RUNNER':
        return (
          'slider.horizontal.3',
          v('runner') == 'local' ? L("reviewer artık bu Mac'te çalışıyor", 'the reviewer now runs on this Mac') : L("reviewer artık Claude'un bulutunda çalışıyor", "the reviewer now runs in Claude's cloud"),
          Tone.off
        );
      case 'SECOND-START':
        return ('person.2', L('${v('task')} için $secondBy ikinci görüş veriyor', '$secondBy gives a second opinion on ${v('task')}'), Tone.calm);
      case 'SECOND-END':
        final ok = v('verdict') == 'ok';
        if (v('verdict') == 'failed' || v('verdict') == 'unclear') {
          // 3.0.146: no opinion is no concern
          return ('person.2.slash', L('${v('task')} için ikinci görüş alınamadı ($secondBy)', 'Could not get the second opinion on ${v('task')} ($secondBy)'), Tone.warn);
        }
        return (
          ok ? 'person.2.fill' : 'person.2.badge.gearshape',
          ok
              ? L('$secondBy ${v('task')} için sorun görmedi', '$secondBy saw no problem in ${v('task')}')
              : L('$secondBy ${v('task')} için endişe bildirdi (${v('verdict')})', '$secondBy raised a concern about ${v('task')} (${v('verdict')})'),
          ok ? Tone.good : Tone.warn
        );
      case 'SECOND-FAILED':
        return ('person.2.slash', L('${v('task')} için ikinci görüş alınamadı ($secondBy)', 'Could not get the second opinion on ${v('task')} ($secondBy)'), Tone.warn);
      case 'SHIPPED':
        final what = v('what').replaceAll('-', ' ');
        return ('shippingbox', L('çıkan iş: $what', 'shipped: $what'), Tone.good);
      case 'RATING':
        if (isOwner(v('by'))) {
          return ('star', L('${v('task')} puanladın: ${ratingName(v('rating'))}', 'you rated ${v('task')}: ${ratingName(v('rating'))}'), Tone.mine);
        }
        return (
          'star',
          L('${auditorName(v('by'))} ${v('task')} için not verdi: ${ratingName(v('rating'))}', '${auditorName(v('by'))} rated ${v('task')}: ${ratingName(v('rating'))}'),
          v('rating') == 'bad' ? Tone.warn : Tone.calm
        );
      case 'AUDIT-PICK':
        return ('dice', L('${v('task')} denetime seçildi', '${v('task')} picked for the audit'), Tone.calm);
      case 'AUDIT-START':
        return ('sparkles', L('${auditorName(v('auditor'))} ${v('task')} görevini puanlıyor', '${auditorName(v('auditor'))} is rating ${v('task')}'), Tone.calm);
      case 'AUDIT-END' when v('rating') == 'limit':
        return (
          'hourglass',
          L('${auditorName(v('auditor'))} limiti doldu; ${v('task')} limit açılınca puanlanacak', "${auditorName(v('auditor'))}'s limit is used up; ${v('task')} is rated once it is open again"),
          Tone.warn
        );
      case 'AUDIT-WAIT':
        return ('hourglass', L('Codex denetimi bekliyor: limitinin kalanı sana ayrıldı (${codexUsed(v('five'), v('week'))})', 'The Codex audit waits: what is left of its limit is yours (${codexUsed(v('five'), v('week'))})'), Tone.calm);
      case 'APPRAISE-WAIT' when v('reason') == 'room':
        return ('hourglass', L('Codex okuması bekliyor: limitinin kalanı sana ayrıldı (${codexUsed(v('five'), v('week'))})', 'The Codex reading waits: what is left of its limit is yours (${codexUsed(v('five'), v('week'))})'), Tone.calm);
      case 'APPRAISE-WAIT' when v('reason') == 'limit':
        return ('hourglass', L('Codex puanlaması Codex limitinin açılmasını bekliyor', "The Codex appraisal waits for Codex's limit to open"), Tone.warn);
      case 'AUDIT-END':
        final r = v('rating');
        final rated = good.contains(r);
        return (
          rated ? 'sparkles' : 'exclamationmark.triangle',
          rated
              ? L('${auditorName(v('auditor'))} ${v('task')} için notunu verdi: ${ratingName(r)}', '${auditorName(v('auditor'))} rated ${v('task')}: ${ratingName(r)}')
              : L('${auditorName(v('auditor'))} ${v('task')} görevini puanlayamadı', '${auditorName(v('auditor'))} could not rate ${v('task')}'),
          rated ? Tone.calm : Tone.warn
        );
      case 'AUDIT-FAILED':
        return ('exclamationmark.triangle', L('${auditorName(v('auditor'))} denetime başlayamadı (${v('reason')})', '${auditorName(v('auditor'))} could not start the audit (${v('reason')})'), Tone.warn);
      case 'AUDIT-ASKED':
        return (
          'questionmark.bubble',
          L('${auditorName(v('auditor'))} ${v('task')} için "kötü" dedi; sana soruldu (${v('q')})', '${auditorName(v('auditor'))} said "bad" for ${v('task')}; you were asked (${v('q')})'),
          Tone.warn
        );
      case 'AUDIT-CLOSED':
        return ('checkmark.bubble', L('${v('task')} denetim sorusu kapandı (${v('q')})', 'audit question for ${v('task')} closed (${v('q')})'), Tone.calm);
      case 'DRILL-MONTHLY':
        return ('calendar.badge.clock', L('aylık tatbikat başladı', 'monthly drill started'), Tone.calm);
    }
    return null;
  }

  /// Flarmony's own upkeep in words: releases, self-tests, backups, drills, previews, settings (2.7.1).
  static EventLook? upkeep(String ev, String Function(String) v) {
    final project = v('project').isNotEmpty;
    switch (ev) {
      case 'DEPLOY':
        return ('arrow.up.circle', L('Flarmony ${v('version')} canlıya girdi', 'Flarmony ${v('version')} went live'), Tone.good);
      case 'ROLLBACK':
        return ('arrow.uturn.backward.circle', L('Flarmony ${v('to')} sürümüne geri alındı', 'Flarmony rolled back to ${v('to')}'), Tone.warn);
      case 'NEXT':
        return ('shippingbox', L('yeni sürüm denenmeye hazır (${v('version')})', 'a new release is ready to test (${v('version')})'), Tone.calm);
      case 'SELFTEST-START':
        return ('checklist', L("Flarmony'nin testleri bu Mac'te başladı", "Flarmony's tests started on this Mac"), Tone.calm);
      case 'SELFTEST-END':
        return v('rc') == '0'
            ? ('checkmark.seal', L("Flarmony'nin testleri geçti", "Flarmony's tests passed"), Tone.good)
            : ('xmark.seal', L("Flarmony'nin testleri geçmedi", "Flarmony's tests failed"), Tone.bad);
      case 'SELFTEST-TIMEOUT':
        return ('timer', L("Flarmony'nin testleri çok uzadı; durduruldu", "Flarmony's tests took too long; stopped"), Tone.warn);
      case 'BACKUP-PUSH' || 'BACKUP-SETUP':
        return ('externaldrive.badge.checkmark', L('GitHub yedeği alındı', 'GitHub backup done'), Tone.off);
      case 'BACKUP-FAILED' || 'BACKUP-REFUSED':
        return ('externaldrive.badge.xmark', L('GitHub yedeği alınamadı', 'GitHub backup failed'), Tone.warn);
      case 'BACKUP-TAG-FIXED':
        return ('tag', L('GitHub yedeğinde ${v('tag')} düzeltildi', '${v('tag')} fixed in the GitHub backup'), Tone.calm);
      case 'AUDITOR-SET':
        final m = v('model') == '-' || v('model').isEmpty ? '' : ' (${v('model')})';
        if (project) {
          // a project's own auditor (3.0.73; the row names the project)
          return switch (v('auditor')) {
            'off' => ('slider.horizontal.3', L('bu projenin denetimi kapalı', "this project's audit is off"), Tone.calm),
            'default' => ('slider.horizontal.3', L('bu projenin denetçisi genel denetçi', "this project's auditor is the weekly auditor"), Tone.calm), // before 3.0.99
            'owner' => ('slider.horizontal.3', L('bu projenin denetimini sen yapıyorsun', "you do this project's audit"), Tone.calm),
            _ => ('slider.horizontal.3', L('bu projenin denetçisi: ${auditorName(v('auditor'))}', "this project's auditor: ${auditorName(v('auditor'))}") + m, Tone.calm),
          };
        }
        // the weekly auditor of the whole of Flarmony, before 3.0.99
        return (
          'slider.horizontal.3',
          isOwner(v('auditor'))
              ? L('haftalık denetimi artık sen yapıyorsun', 'you do the weekly audit from now on')
              : L('haftalık denetçi: ${auditorName(v('auditor'))}', 'weekly auditor: ${auditorName(v('auditor'))}') + m,
          Tone.calm
        );
      case 'AUDIT-MOVED': // 3.0.99: the weekly auditor went into each project with no auditor of its own
        return (
          'arrow.triangle.branch',
          L('haftalık denetçi (${auditorName(v('auditor'))}) projelerin kendi ayarına taşındı; oran %${v('pct')}',
              "the weekly auditor (${auditorName(v('auditor'))}) moved into each project's own setting; share ${v('pct')}%"),
          Tone.calm
        );
      case 'APPRAISE-REQUESTED' when project: // a project's (3.0.74)
        return (
          'text.magnifyingglass',
          L('${shownName(v('project'))} için Codex puanlaması istendi', 'Codex appraisal of ${shownName(v('project'))} requested') + (v('via') == 'schedule' ? L(' (otomatik, gece)', ' (scheduled, at night)') : ''),
          Tone.calm
        );
      case 'APPRAISE-START' when project:
        return ('text.magnifyingglass', L('Codex ${shownName(v('project'))} projesini puanlıyor (${v('sha')})', 'Codex is appraising ${shownName(v('project'))} (${v('sha')})'), Tone.calm);
      case 'APPRAISE-END' when project:
        final hi = v('high').isEmpty ? '' : L(', ${v('high')}/9 kriter 85+', ', ${v('high')}/9 criteria at 85+');
        return ('text.magnifyingglass', L('Codex ${shownName(v('project'))} projesine ${v('score')}/100 verdi', 'Codex gave ${shownName(v('project'))} ${v('score')}/100') + hi, Tone.good);
      case 'APP-UPDATE-START' when v('from') == '-': // 3.0.137: no app yet, the install could not get it
        return ('arrow.triangle.2.circlepath', L('uygulama kuruluyor: ${v('version')}', 'the app is being installed: ${v('version')}'), Tone.calm);
      case 'APP-UPDATE-START':
        return ('arrow.triangle.2.circlepath', L('uygulama ${v('version')} sürümüne güncelleniyor (${v('from')} idi)', 'the app is being updated to ${v('version')} (it was ${v('from')})'), Tone.calm);
      case 'SANDBOX-DENIES-CUT':
        return (
          'list.bullet.indent',
          L("${shownName(v('project'))} için sandbox engel listesi ${v('paths')} yol; ${v('kept')}'sı yazıldı, gerisini guard tutar",
              'the sandbox deny list of ${shownName(v('project'))} had ${v('paths')} paths; ${v('kept')} were written, the guard keeps the rest'),
          Tone.warn
        );
      case 'STATE-WRITE-FAILED':
        return (
          'exclamationmark.arrow.triangle.2.circlepath',
          L('bir dosya (${v('file')}, ${v('key')}) yazılamadı', 'a file (${v('file')}, ${v('key')}) could not be written') +
              (RegExp(r'^\d+$').hasMatch(v('held_by')) ? L(': başka bir yazar tutuyordu', ': another writer held it') : (v('reason').isEmpty ? '' : ' (${v('reason')})')),
          Tone.warn
        );
      case 'SANDBOX-PROBE-START':
        return ('lock.shield', L('sandbox denemesi başladı', 'the sandbox probe started'), Tone.calm);
      case 'SANDBOX-PROBE':
        return switch (v('result')) {
          'refused' => ('lock.shield.fill', L('sandbox denemesi: korunan dosyaya yazma işletim sistemince engellendi', 'sandbox probe: the write to a protected file was refused by the OS'), Tone.good),
          'written' => (
              'lock.open.trianglebadge.exclamationmark',
              L('sandbox denemesi: korunan dosya yazılabildi, engel tutmadı', 'sandbox probe: the protected file could be written, the barrier did not hold'),
              Tone.bad
            ),
          _ => ('lock.shield', L('sandbox denemesi yapılamadı (${v('result')})', 'the sandbox probe did not run (${v('result')})'), Tone.warn),
        };
      case 'APP-RESTORED':
        return ('arrow.uturn.backward.circle', L('uygulama yerinde yoktu; önceki sürümü geri kondu', 'the app was missing; its previous version was put back'), Tone.warn);
      case 'APP-UPDATED':
        if (v('reopen') == 'no') {
          // 3.0.42: it was running and did not open again
          return ('exclamationmark.triangle', L('uygulama güncellendi: ${v('version')}, ama yeniden açılamadı', 'the app was updated: ${v('version')}, but it did not open again'), Tone.warn);
        }
        return ('checkmark.app', L('uygulama güncellendi: ${v('version')} (${v('sha')})', 'the app was updated: ${v('version')} (${v('sha')})'), Tone.good);
      case 'APP-UPDATE-FAILED' when v('reason') == 'not-reopened': // 3.0.54: in place, but closed
        return (
          'exclamationmark.triangle',
          L('uygulama güncellendi: ${v('version')}, ama yeniden açılamadı; Flarmony açmayı deneyecek', 'the app was updated: ${v('version')}, but it did not open again; Flarmony will try to open it'),
          Tone.warn
        );
      case 'AGY-PROBE': // M3: does this Antigravity CLI run Flarmony's hook in a headless run, and does its deny hold
        if (v('hook') == 'yes' && v('deny') == 'yes') {
          return ('lock.doc', L("Antigravity ${v('version')}: Flarmony'nin hook'u çalışıyor ve adımı durdurabiliyor", "Antigravity ${v('version')}: Flarmony's hook runs and can stop a step"), Tone.good);
        }
        return ('exclamationmark.triangle', L("Antigravity ${v('version')}: Flarmony'nin hook'u tutmadı (${v('why')})", "Antigravity ${v('version')}: Flarmony's hook did not hold (${v('why')})"), Tone.warn);
      case 'AGY-TOOLS': // M3: the tool names this Antigravity CLI uses, for the adapter's guard
        if (v('why').isEmpty) return ('wrench.and.screwdriver', L('Antigravity ${v('version')} araçları: ${v('tools')}', 'Antigravity ${v('version')} tools: ${v('tools')}'), Tone.calm);
        return ('exclamationmark.triangle', L('Antigravity ${v('version')}: araçları okunamadı (${v('why')})', 'Antigravity ${v('version')}: its tools could not be read (${v('why')})'), Tone.warn);
      case 'CODEX-WRITESCOPE': // M2: does this Codex hold the write profile (its project and the state, not the settings)
        if (v('result') == 'ok') {
          return (
            'lock.doc',
            L('Codex ${v('version')}: görev çalıştırırsa yalnız kendi projesine ve durum klasörüne yazabilir', 'Codex ${v('version')}: when it runs tasks it writes only its project and the state folder'),
            Tone.good
          );
        }
        return ('exclamationmark.triangle', L("Codex ${v('version')} yazma sınırını tutmadı (${v('why')}); Codex'te görev başlamaz", 'Codex ${v('version')} did not hold the write limit (${v('why')}); no task starts on Codex'), Tone.warn);
      case 'CODEX-READSCOPE': // 3.0.55: does this Codex hold "read only your folder"
        if (v('result') == 'ok') {
          return ('lock.doc', L('Codex ${v('version')}: puanlama ve denetim yalnız kendi klasörünü okuyor', 'Codex ${v('version')}: the appraisal and the audit read only their folder'), Tone.good);
        }
        return (
          'exclamationmark.triangle',
          L('Codex ${v('version')} klasör sınırını tutmadı (${v('why')}); ayar açıkken denetim ve puanlama başlamaz', 'Codex ${v('version')} did not hold the folder limit (${v('why')}); while the setting asks for it, audits and appraisals do not start'),
          Tone.warn
        );
      case 'APP-REOPEN':
        if (v('result') == 'yes') return ('checkmark.app', L('uygulama yeniden açık', 'the app is open again'), Tone.good);
        return ('exclamationmark.triangle', L('uygulama hâlâ kapalı (deneme ${v('try')}/3)', 'the app is still closed (try ${v('try')}/3)'), Tone.warn);
      case 'APP-UPDATE-FAILED' when v('rc') == '3': // 3.0.137: not on the release yet, or the download broke off
        return (
          'clock',
          L('uygulamanın ${v('version')} sürümü henüz indirilemedi; yarım saat sonra yeniden denenecek', 'the app at ${v('version')} could not be downloaded yet; tried again in half an hour'),
          Tone.calm
        );
      case 'APP-UPDATE-FAILED' when v('reason') == 'the-old-app-could-not-be-put-back': // 3.0.147: "the old one runs" was said
        return ('exclamationmark.triangle', L('uygulama güncellenemedi ve eskisi yerine konamadı; kurulum komutunu yeniden çalıştır', 'the app could not be updated and the old one could not be put back; run the install command again'), Tone.bad);
      case 'APP-UPDATE-FAILED' || 'APP-UPDATE-TIMEOUT':
        return ('exclamationmark.triangle', L('uygulama güncellenemedi; eski hali çalışıyor (nedeni: flarmony app)', 'the app could not be updated; the old one runs (why: flarmony app)'), Tone.warn);
      case 'FLUTTER-APP-START': // 3.0.120 (PLAN-FLUTTER D3): the Flutter app beside the Swift one
        return ('hammer', L('Flutter uygulaması ${v('version')} sürümüyle derleniyor (Flarmony Flutter)', 'the Flutter app is being built at ${v('version')} (Flarmony Flutter)'), Tone.calm);
      case 'FLUTTER-APP-UPDATED':
        if (v('open') == 'no') {
          return ('exclamationmark.triangle', L('Flutter uygulaması kuruldu: ${v('version')}, ama açılamadı', 'the Flutter app was built: ${v('version')}, but it did not open'), Tone.warn);
        }
        return ('checkmark.app', L('Flutter uygulaması kuruldu: ${v('version')} (${v('sha')})', 'the Flutter app was built: ${v('version')} (${v('sha')})'), Tone.good);
      case 'FLUTTER-APP-FAILED' || 'FLUTTER-APP-TIMEOUT':
        return ('exclamationmark.triangle', L('Flutter uygulaması derlenemedi; Flarmony.app etkilenmedi', 'the Flutter app could not be built; Flarmony.app is not touched'), Tone.warn);
      case 'APPRAISE-FAILED' when v('reason') == 'stopped': // 3.0.147: the owner stopped it
        return ('stop.circle', L('kod denetimi durduruldu (${v('parts').isEmpty ? '-' : v('parts')} parça okunmadı)', 'the reading of the code was stopped (${v('parts').isEmpty ? '-' : v('parts')} parts not read)'), Tone.off);
      case 'APPRAISE-FAILED' || 'APPRAISE-TIMEOUT' || 'APPRAISE-REFUSED':
        final who = project ? '${shownName(v('project'))}: ' : ''; // a project's (3.0.74)
        final why = v('reason').isEmpty ? v('after') : v('reason');
        return ('text.magnifyingglass', who + L('Codex puanlaması olmadı ($why)', 'Codex appraisal failed ($why)'), Tone.warn);
      case 'PERMISSION-ASKED':
        return ('lock.shield', L('sandbox izni istendi (${v('p')}): soru ${v('q')}', 'sandbox permission asked (${v('p')}): question ${v('q')}'), Tone.warn);
      case 'PERMISSION-GRANTED':
        return (
          'lock.open',
          v('via') == 'before' ? L('sandbox izni zaten vardı (${v('p')})', 'the sandbox permission was already there (${v('p')})') : L('sandbox iznini verdin (${v('p')})', 'you gave the sandbox permission (${v('p')})'),
          Tone.good
        );
      case 'PERMISSION-DENIED':
        return ('lock', L('sandbox iznini vermedin (${v('p')})', 'you did not give the sandbox permission (${v('p')})'), Tone.calm);
      case 'PERMISSION-REFUSED':
        return ('xmark.shield', L('Flarmony bir sandbox iznini reddetti (${v('p')})', 'Flarmony refused a sandbox permission (${v('p')})'), Tone.calm);
      case 'DRILL-START':
        return ('figure.run', v('agent') == 'codex' ? L('tatbikat başladı (görevleri Codex yapıyor)', 'drill started (Codex does the tasks)') : L('tatbikat başladı', 'drill started'), Tone.calm);
      case 'DRILL-PASSED':
        return ('checkmark.shield', L('tatbikat geçti', 'drill passed'), Tone.good);
      case 'DRILL-FAILED':
        return ('xmark.shield', L('tatbikat başlayamadı', 'drill could not start'), Tone.warn);
      case 'DRILL-STOP':
        return ('stop.circle', L('tatbikat bitti', 'drill ended'), Tone.off);
      case 'PREVIEW-START':
        return ('hammer', L('uygulamanın önizlemesi derleniyor', "building the app's preview"), Tone.calm);
      case 'PREVIEW-BUILT':
        return ('hammer', L('önizleme hazır (Flarmony Preview)', 'preview ready (Flarmony Preview)'), Tone.off);
      case 'PREVIEW-FAILED':
        return ('hammer', L('önizleme derlenemedi', 'the preview could not be built'), Tone.warn);
      case 'PREVIEW-STOP':
        return ('hammer', L('önizleme kapatıldı', 'preview closed'), Tone.off);
      case 'PROJECT-SET':
        return ('slider.horizontal.3', L('proje ayarı değişti', 'project setting changed'), Tone.off);
      case 'INIT':
        return ('wrench.and.screwdriver', L('Flarmony bu makineye kuruldu', 'Flarmony was installed on this machine'), Tone.good);
    }
    return null;
  }
}
