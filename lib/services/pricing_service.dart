class PricingService {
  static const double platformFeeRate = 0.20;

  static const Map<String, double> basePrices = {
    'Standard Cleaning': 500,
    'House Cleaning': 800,
    'Deep Cleaning': 1500,
    'Move Out Cleaning': 2500,
    'Office Cleaning': 3000,
  };

  static double calculatePrice({
    required String serviceType,
    int extraRooms = 0,
    int extraBathrooms = 0,
    double distanceFee = 0,
    double suppliesFee = 0,
  }) {
    final basePrice = basePrices[serviceType] ?? 500;
    return basePrice +
        (extraRooms * 100) +
        (extraBathrooms * 75) +
        distanceFee +
        suppliesFee;
  }

  static double platformFee(double amount) => amount * platformFeeRate;

  static double cleanerEarnings(double amount) => amount - platformFee(amount);

  static String money(num value) => '₱${value.toStringAsFixed(2)}';
}
