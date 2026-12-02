class PredictionResult {
  final double hargaMin;
  final double estimasiHarga;
  final double hargaMax;
  final double persentaseKeberhasilan;

  const PredictionResult({
    required this.hargaMin,
    required this.estimasiHarga,
    required this.hargaMax,
    required this.persentaseKeberhasilan,
  });

  factory PredictionResult.fromJson(Map<String, dynamic> json) {
    return PredictionResult(
      hargaMin: (json['harga_min'] as num).toDouble(),
      estimasiHarga: (json['estimasi_harga'] as num).toDouble(),
      hargaMax: (json['harga_max'] as num).toDouble(),
      persentaseKeberhasilan: (json['persentase_keberhasilan'] as num?)?.toDouble() ?? 90.0,
    );
  }
}