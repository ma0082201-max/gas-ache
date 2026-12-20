import 'dart:async';

import 'areas.dart';
import 'models.dart';
import 'report_service.dart';
import 'status_repository.dart';

/// Sample data for the live preview and for builds without Firebase.
///
/// Everything here is generated on the phone, labelled as a sample in the UI,
/// and never sent anywhere. Numbers are random but stable within an hour, so
/// the screen doesn't flicker on every rebuild.
class DemoBackend {
  DemoBackend(this.catalog, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now {
    _seed();
  }

  final AreaCatalog catalog;
  final DateTime Function() _clock;

  final Map<String, AreaStatus> _status = {};
  final Map<String, List<HourBucket>> _history = {};
  final List<Notice> _notices = [];
  final _changes = StreamController<void>.broadcast();

  /// Small deterministic generator (no dart:math Random, so results are the
  /// same on every platform for the same seed).
  static int _hash(String s) {
    var h = 0x811C9DC5;
    for (final c in s.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0x7FFFFFFF;
    }
    return h;
  }

  static int _pick(String key, int bound) => _hash(key) % bound;

  void _seed() {
    final now = _clock();
    final hourKey = '${now.year}-${now.month}-${now.day}-${now.hour}';
    for (final area in catalog.all) {
      final k = '${area.id}|$hourKey';
      final stale = _pick('$k|stale', 10) == 0;
      final gasRoll = _pick('$k|gas', 100);
      final gasState = gasRoll < 52 ? ReportState.ache : (gasRoll < 72 ? ReportState.low : ReportState.nai);
      final gasPeople = 1 + _pick('$k|gp', 9);
      final powerState = _pick('$k|power', 100) < 72 ? ReportState.ache : ReportState.nai;
      final powerPeople = 1 + _pick('$k|pp', 7);
      _status[area.id] = AreaStatus(
        areaId: area.id,
        gas: UtilityStatus(
          state: gasState,
          confirmations: gasPeople,
          reporters: gasPeople + _pick('$k|gx', 2),
          confirmed: gasPeople >= 3,
          lastReportAt: now.subtract(Duration(minutes: stale ? 200 : 2 + _pick('$k|gt', 70))),
        ),
        power: UtilityStatus(
          state: powerState,
          confirmations: powerPeople,
          reporters: powerPeople,
          confirmed: powerPeople >= 3,
          lastReportAt: now.subtract(Duration(minutes: stale ? 260 : 3 + _pick('$k|pt', 90))),
        ),
      );
      _history[area.id] = _makeHistory(area.id, now);
    }

    final first = catalog.zones.first.areas.take(4).map((a) => a.id).toList();
    final second = catalog.zones.length > 2 ? catalog.zones[2].areas.take(2).map((a) => a.id).toList() : first;
    final today = DateTime(now.year, now.month, now.day);
    _notices.addAll([
      Notice(
        id: 'demo-1',
        source: NoticeSource.other,
        utility: Utility.gas,
        areaIds: first,
        startsAt: today.add(const Duration(hours: 10)),
        endsAt: today.add(const Duration(hours: 18)),
        summaryBn: 'নমুনা নোটিশ: পাইপলাইন মেরামতের জন্য সকাল ১০টা থেকে সন্ধ্যা ৬টা পর্যন্ত গ্যাস বন্ধ থাকবে।',
        summaryEn: 'Sample notice: gas off from 10 am to 6 pm for pipeline repair.',
        sourceUrl: '',
        createdAt: today,
      ),
      Notice(
        id: 'demo-2',
        source: NoticeSource.other,
        utility: Utility.power,
        areaIds: second,
        startsAt: today.add(const Duration(days: 1, hours: 9)),
        endsAt: today.add(const Duration(days: 1, hours: 13)),
        summaryBn: 'নমুনা নোটিশ: লাইনের কাজের জন্য আগামীকাল সকাল ৯টা থেকে দুপুর ১টা পর্যন্ত বিদ্যুৎ থাকবে না।',
        summaryEn: 'Sample notice: no power tomorrow from 9 am to 1 pm for line work.',
        sourceUrl: '',
        createdAt: today,
      ),
    ]);
  }

  /// A believable day: gas weak or off in the morning and afternoon, back at night.
  List<HourBucket> _makeHistory(String areaId, DateTime now) {
    final out = <HourBucket>[];
    final current = DateTime(now.year, now.month, now.day, now.hour);
    for (var i = 0; i < 24; i++) {
      final start = current.subtract(Duration(hours: i));
      final key = '$areaId|${start.toIso8601String()}';
      if (_pick('$key|empty', 10) < 3) continue;
      final h = start.hour;
      final offHours = h >= 9 && h < 17;
      final lowHours = (h >= 7 && h < 9) || (h >= 17 && h < 20);
      final gas = <ReportState, int>{
        ReportState.ache: offHours ? _pick('$key|a', 2) : 1 + _pick('$key|a', 5),
        ReportState.low: lowHours ? 1 + _pick('$key|l', 4) : _pick('$key|l', 2),
        ReportState.nai: offHours ? 2 + _pick('$key|n', 5) : _pick('$key|n', 2),
      }..removeWhere((_, v) => v == 0);
      final power = <ReportState, int>{
        ReportState.ache: 1 + _pick('$key|pa', 3),
        if (_pick('$key|pn', 6) == 0) ReportState.nai: 2 + _pick('$key|pn2', 3),
      };
      out.add(HourBucket(hourStart: start, gas: gas, power: power));
    }
    return out;
  }

  AreaStatus statusOf(String areaId) => _status[areaId] ?? AreaStatus.empty(areaId);

  Stream<T> _live<T>(T Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  /// Applies a report from "you": your report counts as one more person.
  UtilityStatus applyReport(String areaId, Utility utility, ReportState state) {
    final now = _clock();
    final current = statusOf(areaId);
    final old = current.of(utility);
    final agrees = old.state == state && old.displayAt(now, const Duration(hours: 2)) != DisplayState.unknown;
    final people = agrees ? old.confirmations + 1 : 1;
    final next = UtilityStatus(
      state: state,
      confirmations: people,
      reporters: agrees ? old.reporters + 1 : 1,
      confirmed: people >= 3,
      lastReportAt: now,
    );
    _status[areaId] = utility == Utility.gas
        ? AreaStatus(areaId: areaId, gas: next, power: current.power)
        : AreaStatus(areaId: areaId, gas: current.gas, power: next);

    final hour = DateTime(now.year, now.month, now.day, now.hour);
    final list = _history[areaId] ?? <HourBucket>[];
    final idx = list.indexWhere((b) => b.hourStart == hour);
    final bucket = idx >= 0 ? list[idx] : HourBucket(hourStart: hour, gas: const {}, power: const {});
    final counts = {...bucket.of(utility)};
    counts[state] = (counts[state] ?? 0) + 1;
    final updated = utility == Utility.gas
        ? HourBucket(hourStart: hour, gas: counts, power: bucket.power)
        : HourBucket(hourStart: hour, gas: bucket.gas, power: counts);
    if (idx >= 0) {
      list[idx] = updated;
    } else {
      list.insert(0, updated);
    }
    _history[areaId] = list;
    _changes.add(null);
    return next;
  }

  /// Diary entries for the last 6 days, so the Diary screen shows a pattern.
  List<DiaryEvent> sampleDiary() {
    final now = _clock();
    final events = <DiaryEvent>[];
    for (var d = 6; d >= 1; d--) {
      final day = DateTime(now.year, now.month, now.day - d);
      events
        ..add(DiaryEvent(utility: Utility.gas, state: ReportState.low, at: day.add(const Duration(hours: 8, minutes: 10))))
        ..add(DiaryEvent(utility: Utility.gas, state: ReportState.nai, at: day.add(const Duration(hours: 10, minutes: 30))))
        ..add(DiaryEvent(
          utility: Utility.gas,
          state: ReportState.ache,
          at: day.add(Duration(hours: 21, minutes: 40 + _pick('diary$d', 70))),
        ));
    }
    return events;
  }

  void dispose() => _changes.close();
}

class DemoStatusRepository implements StatusRepository {
  DemoStatusRepository(this.backend);
  final DemoBackend backend;

  @override
  Stream<AreaStatus> watchArea(String areaId) => backend._live(() => backend.statusOf(areaId));

  @override
  Stream<Map<String, AreaStatus>> watchAll() => backend._live(() => Map.of(backend._status));

  @override
  Stream<List<HourBucket>> watchHistory(String areaId, DateTime since) =>
      backend._live(() => [...?backend._history[areaId]].where((b) => !b.hourStart.isBefore(since)).toList());

  @override
  Stream<List<Notice>> watchNotices({List<String>? areaIds}) => backend._live(() => areaIds == null
      ? List.of(backend._notices)
      : backend._notices.where((n) => n.areaIds.any(areaIds.contains)).toList());

  @override
  Stream<Sponsor?> watchSponsor(String sponsorId) => Stream.value(null);
}

/// Reports go into the sample data only; nothing leaves the phone.
class DemoReportService implements ReportService {
  DemoReportService(this.backend);
  final DemoBackend backend;

  @override
  Future<ReportOutcome> submit({required String areaId, required Utility utility, required ReportState state}) async {
    if (!utility.states.contains(state)) return const ReportFailure(ReportFailureKind.generic);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return ReportSuccess(backend.applyReport(areaId, utility, state));
  }
}
