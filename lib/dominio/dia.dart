/// Datas do app são guardadas como "dia" (epochDay: dias desde 01/01/1970), sem hora,
/// igual à versão Kotlin (`LocalDate.toEpochDay()`), para manter o banco compatível.
library;

const _msPorDia = 86400000;

int diaDe(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ _msPorDia;

int diaDeHoje() => diaDe(DateTime.now());

/// Data (UTC, meia-noite) correspondente ao [dia].
DateTime dataDoDia(int dia) => DateTime.fromMillisecondsSinceEpoch(dia * _msPorDia, isUtc: true);

String _dois(int n) => n.toString().padLeft(2, '0');

/// dd/MM/yyyy
String diaBr(int dia) {
  final d = dataDoDia(dia);
  return '${_dois(d.day)}/${_dois(d.month)}/${d.year}';
}

/// yyyy-MM-dd
String diaIso(int dia) {
  final d = dataDoDia(dia);
  return '${d.year}-${_dois(d.month)}-${_dois(d.day)}';
}

bool mesmoMes(int a, int b) {
  final da = dataDoDia(a), db = dataDoDia(b);
  return da.year == db.year && da.month == db.month;
}
