import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const sampleRate = 22050;
const musicDuration = 40.0;
const seamDuration = 2.0;

void main() {
  final zen = _createZen();
  final rain = _createRain();
  final forest = _createForest();
  final move = _createMove();
  final win = _createWin();

  _writeWav('assets/audio/music.wav', zen);
  _writeWav('assets/audio/music_rain.wav', rain);
  _writeWav('assets/audio/music_forest.wav', forest);
  _writeWav('assets/audio/move.wav', move);
  _writeWav('assets/audio/win.wav', win);

  _report('music.wav', zen);
  _report('music_rain.wav', rain);
  _report('music_forest.wav', forest);
  _report('move.wav', move);
  _report('win.wav', win);
}

List<double> _createZen() {
  final fadeSamples = (sampleRate * seamDuration).toInt();
  final loopSamples = (sampleRate * musicDuration).toInt();
  final raw = List<double>.filled(loopSamples + fadeSamples, 0);
  const voices = [
    (73.416, 0.080, 0.00),
    (146.832, 0.070, 0.13),
    (220.000, 0.048, 0.31),
    (293.665, 0.036, 0.47),
    (349.228, 0.030, 0.62),
    (391.995, 0.025, 0.78),
    (523.251, 0.018, 0.91),
  ];
  const notes = [587.330, 698.456, 783.991, 880.000, 1046.502];

  for (var i = 0; i < raw.length; i++) {
    final t = i / sampleRate;
    var sample = 0.0;
    for (final (frequency, amplitude, phase) in voices) {
      final movement = 0.76 + 0.24 * sin(2 * pi * (t / 20 + phase));
      final tone =
          sin(2 * pi * frequency * t + phase * pi) +
          0.22 * sin(2 * pi * frequency * 2 * t + phase * 2 * pi) +
          0.07 * sin(2 * pi * frequency * 3 * t);
      sample += amplitude * movement * tone;
    }
    raw[i] = sample;
  }

  const bellStep = 5.0;
  for (
    var start = 1.0, index = 0;
    start < musicDuration + seamDuration;
    start += bellStep, index++
  ) {
    _addBell(
      raw,
      start,
      notes[index % notes.length],
      amplitude: 0.105,
      decay: 1.15,
      duration: 3.8,
    );
    if (index.isOdd) {
      _addBell(
        raw,
        start + bellStep * 0.25,
        notes[(index + 2) % notes.length] / 2,
        amplitude: 0.105 * 0.43,
        decay: 1.5,
        duration: 3.2,
      );
    }
  }

  return _normalize(_seamlessLoop(raw, loopSamples, fadeSamples), -18);
}

List<double> _createRain() {
  final fadeSamples = (sampleRate * seamDuration).toInt();
  final loopSamples = (sampleRate * musicDuration).toInt();
  final raw = List<double>.filled(loopSamples + fadeSamples, 0);
  final random = Random(47);
  const voices = [
    (65.406, 0.070, 0.08),
    (130.813, 0.052, 0.22),
    (196.000, 0.034, 0.39),
    (261.626, 0.024, 0.55),
    (329.628, 0.018, 0.71),
  ];
  var rumble = 0.0;
  var previousNoise = 0.0;

  for (var i = 0; i < raw.length; i++) {
    final t = i / sampleRate;
    var sample = 0.0;
    for (final (frequency, amplitude, phase) in voices) {
      final movement = 0.78 + 0.22 * sin(2 * pi * (t / 24 + phase));
      sample +=
          amplitude *
          movement *
          (sin(2 * pi * frequency * t + phase * pi) +
              0.18 * sin(2 * pi * frequency * 2 * t + phase * 2 * pi));
    }
    final noise = random.nextDouble() * 2 - 1;
    rumble = rumble * 0.985 + noise * 0.015;
    final hiss = noise - previousNoise;
    previousNoise = noise;
    sample += rumble * 0.05 + hiss * 0.012;
    raw[i] = sample;
  }

  for (
    var start = 0.4;
    start < musicDuration + seamDuration;
    start += 0.12 + random.nextDouble() * 0.5
  ) {
    _addDroplet(raw, start, amplitude: 0.05 + random.nextDouble() * 0.06, random: random);
  }

  const notes = [220.000, 261.626, 293.665, 349.228, 392.000];
  for (
    var start = 2.0, index = 0;
    start < musicDuration + seamDuration;
    start += 5.5 + random.nextDouble() * 4.0, index++
  ) {
    _addBell(
      raw,
      start,
      notes[index % notes.length],
      amplitude: 0.080,
      decay: 0.85,
      duration: 4.6,
    );
  }

  return _normalize(_seamlessLoop(raw, loopSamples, fadeSamples), -18);
}

List<double> _createForest() {
  final fadeSamples = (sampleRate * seamDuration).toInt();
  final loopSamples = (sampleRate * musicDuration).toInt();
  final raw = List<double>.filled(loopSamples + fadeSamples, 0);
  final random = Random(59);
  const voices = [
    (98.000, 0.060, 0.05),
    (196.000, 0.045, 0.19),
    (293.665, 0.028, 0.36),
    (392.000, 0.020, 0.52),
    (493.883, 0.014, 0.69),
  ];

  for (var i = 0; i < raw.length; i++) {
    final t = i / sampleRate;
    var sample = 0.0;
    for (final (frequency, amplitude, phase) in voices) {
      final movement = 0.80 + 0.20 * sin(2 * pi * (t / 16 + phase));
      sample +=
          amplitude *
          movement *
          (sin(2 * pi * frequency * t + phase * pi) +
              0.20 * sin(2 * pi * frequency * 2 * t + phase * 2 * pi) +
              0.06 * sin(2 * pi * frequency * 3 * t));
    }
    raw[i] = sample;
  }

  const notes = [523.251, 587.330, 659.255, 783.991, 880.000, 1046.502];
  var noteIndex = 2;
  for (
    var start = 1.2;
    start < musicDuration + seamDuration;
    start += 1.55 + random.nextDouble() * 0.35
  ) {
    _addPluck(raw, start, notes[noteIndex], amplitude: 0.055);
    noteIndex = (noteIndex + random.nextInt(3) - 1).clamp(0, notes.length - 1);
    if (random.nextDouble() < 0.18) start += 1.6;
  }

  for (
    var start = 3.0 + random.nextDouble() * 3;
    start < musicDuration + seamDuration;
    start += 5.0 + random.nextDouble() * 5.0
  ) {
    _addChirp(raw, start, random: random);
  }

  return _normalize(_seamlessLoop(raw, loopSamples, fadeSamples), -18);
}

List<double> _createMove() {
  const duration = 0.12;
  final samples = List<double>.filled((sampleRate * duration).toInt(), 0);
  final random = Random(23);
  var previousNoise = 0.0;
  var contact = 0.0;
  for (var i = 0; i < samples.length; i++) {
    final t = i / sampleRate;
    final attack = min(1, t / 0.0018);
    final endFade = min(1, (samples.length - 1 - i) / (sampleRate * 0.02));
    final noise = random.nextDouble() * 2 - 1;
    final click = (noise - previousNoise) * exp(-t * 240) * 0.5;
    previousNoise = noise;
    contact = contact * 0.6 + noise * 0.4;
    final stone =
        sin(2 * pi * 2093 * t) * exp(-t * 170) * 0.20 +
        sin(2 * pi * 3136 * t) * exp(-t * 240) * 0.10 +
        sin(2 * pi * 4300 * t) * exp(-t * 320) * 0.05;
    final board =
        sin(2 * pi * 432 * t) * exp(-t * 60) * 0.20 +
        sin(2 * pi * 218 * t) * exp(-t * 45) * 0.10;
    samples[i] =
        (click + stone + board + contact * exp(-t * 180) * 0.18) *
        attack *
        endFade;
  }
  return _normalize(samples, -21);
}

List<double> _createWin() {
  const duration = 1.55;
  final samples = List<double>.filled((sampleRate * duration).toInt(), 0);
  const notes = [587.330, 698.456, 783.991, 880.000, 1046.502, 1174.659];
  for (var index = 0; index < notes.length; index++) {
    _addBell(
      samples,
      index * 0.13,
      notes[index],
      amplitude: 0.24,
      decay: 3.2,
      duration: 1.1,
    );
  }
  final fadeSamples = (sampleRate * 0.12).toInt();
  for (var i = 0; i < fadeSamples; i++) {
    samples[samples.length - 1 - i] *= i / fadeSamples;
  }
  return _normalize(samples, -17);
}

List<double> _seamlessLoop(List<double> raw, int loopSamples, int fadeSamples) {
  final loop = List<double>.filled(loopSamples, 0);
  for (var i = 0; i < loopSamples; i++) {
    if (i < fadeSamples) {
      final t = i / (fadeSamples - 1);
      final headWeight = t * t * (3 - 2 * t);
      loop[i] = raw[i] * headWeight + raw[loopSamples + i] * (1 - headWeight);
    } else {
      loop[i] = raw[i];
    }
  }
  return loop;
}

void _addBell(
  List<double> samples,
  double start,
  double frequency, {
  required double amplitude,
  required double decay,
  required double duration,
}) {
  final first = (start * sampleRate).round();
  final count = (duration * sampleRate).toInt();
  for (var offset = 0; offset < count; offset++) {
    final index = first + offset;
    if (index < 0 || index >= samples.length) continue;
    final t = offset / sampleRate;
    final attack = min(1, t / 0.012);
    final envelope = attack * exp(-t * decay);
    final tone =
        sin(2 * pi * frequency * t) +
        0.28 * sin(2 * pi * frequency * 2.003 * t) * exp(-t * 1.8) +
        0.08 * sin(2 * pi * frequency * 3.98 * t) * exp(-t * 3.5);
    samples[index] += amplitude * envelope * tone;
  }
}

void _addPluck(
  List<double> samples,
  double start,
  double frequency, {
  required double amplitude,
}) {
  final first = (start * sampleRate).round();
  final count = (1.3 * sampleRate).toInt();
  for (var offset = 0; offset < count; offset++) {
    final index = first + offset;
    if (index < 0 || index >= samples.length) continue;
    final t = offset / sampleRate;
    final attack = min(1, t / 0.006);
    final envelope = attack * exp(-t * 3.4);
    final tone =
        sin(2 * pi * frequency * t) +
        0.32 * sin(2 * pi * frequency * 2 * t) * exp(-t * 5) +
        0.10 * sin(2 * pi * frequency * 3 * t) * exp(-t * 9);
    samples[index] += amplitude * envelope * tone;
  }
}

void _addDroplet(
  List<double> samples,
  double start, {
  required double amplitude,
  required Random random,
}) {
  final first = (start * sampleRate).round();
  final count = (0.03 * sampleRate).toInt();
  final frequency = 1800 + random.nextDouble() * 2200;
  for (var offset = 0; offset < count; offset++) {
    final index = first + offset;
    if (index < 0 || index >= samples.length) continue;
    final t = offset / sampleRate;
    samples[index] += amplitude * exp(-t * 260) * sin(2 * pi * frequency * t);
  }
}

void _addChirp(List<double> samples, double start, {required Random random}) {
  final blips = 2 + random.nextInt(2);
  for (var blip = 0; blip < blips; blip++) {
    final blipStart = start + blip * (0.14 + random.nextDouble() * 0.05);
    final first = (blipStart * sampleRate).round();
    const blipDuration = 0.09;
    final count = (blipDuration * sampleRate).toInt();
    final base = 2500 + random.nextDouble() * 500;
    final sweep = 500 + random.nextDouble() * 400;
    for (var offset = 0; offset < count; offset++) {
      final index = first + offset;
      if (index < 0 || index >= samples.length) continue;
      final t = offset / sampleRate;
      final progress = t / blipDuration;
      final frequency = base + sweep * progress;
      samples[index] +=
          0.030 * sin(pi * progress) * sin(2 * pi * frequency * t);
    }
  }
}

List<double> _normalize(List<double> samples, double targetDb) {
  final rms = sqrt(
    samples.fold<double>(0, (sum, sample) => sum + sample * sample) /
        samples.length,
  );
  final scale = pow(10, targetDb / 20) / rms;
  final normalized = samples.map((sample) => sample * scale).toList();
  final peak = normalized.fold<double>(
    0,
    (value, sample) => max(value, sample.abs()),
  );
  if (peak > 0.98) {
    throw StateError('Сигнал ${targetDb.toStringAsFixed(1)} dB RMS клиппирует');
  }
  return normalized;
}

void _writeWav(String path, List<double> samples) {
  final byteCount = samples.length * 2;
  final data = ByteData(44 + byteCount);
  _writeAscii(data, 0, 'RIFF');
  data.setUint32(4, 36 + byteCount, Endian.little);
  _writeAscii(data, 8, 'WAVE');
  _writeAscii(data, 12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  _writeAscii(data, 36, 'data');
  data.setUint32(40, byteCount, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final value = (samples[i].clamp(-1, 1) * 32767).round();
    data.setInt16(44 + i * 2, value, Endian.little);
  }
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(data.buffer.asUint8List(), flush: true);
}

void _writeAscii(ByteData data, int offset, String value) {
  for (var i = 0; i < value.length; i++) {
    data.setUint8(offset + i, value.codeUnitAt(i));
  }
}

void _report(String name, List<double> samples) {
  final rms = sqrt(
    samples.fold<double>(0, (sum, sample) => sum + sample * sample) /
        samples.length,
  );
  final peak = samples.fold<double>(
    0,
    (value, sample) => max(value, sample.abs()),
  );
  stdout.writeln(
    '$name: ${(samples.length / sampleRate).toStringAsFixed(2)} s, '
    '${(20 * log(rms) / ln10).toStringAsFixed(2)} dB RMS, '
    'peak ${(20 * log(peak) / ln10).toStringAsFixed(2)} dBFS',
  );
}
