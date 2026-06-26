import 'package:flutter/material.dart';

class PurityCalculator extends StatefulWidget {
  const PurityCalculator({super.key});

  @override
  State<PurityCalculator> createState() => _PurityCalculatorState();
}

class _PurityCalculatorState extends State<PurityCalculator> {

  final weightController = TextEditingController();
  final purityController = TextEditingController();
  final targetController = TextEditingController();

  double addGold = 0;
  double finalWeight = 0;

  void calculate() {

    double w = double.tryParse(weightController.text) ?? 0;
    double p = double.tryParse(purityController.text) ?? 0;
    double t = double.tryParse(targetController.text) ?? 0;

    double fine = (w * p) / 100;

    addGold = (fine / (t/100)) - w;

    finalWeight = w + addGold;

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: const Text("Purity Calculator"),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [

            TextField(
              controller: weightController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Current Weight (g)",
              ),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: purityController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Current Purity %",
              ),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: targetController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Target Purity %",
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: calculate,
              child: const Text("Calculate"),
            ),

            const SizedBox(height: 20),

            Text(
              "Add Pure Gold: ${addGold.toStringAsFixed(3)} g",
              style: const TextStyle(fontSize: 18),
            ),

            Text(
              "Final Weight: ${finalWeight.toStringAsFixed(3)} g",
              style: const TextStyle(fontSize: 18),
            ),

          ],
        ),
      ),
    );
  }
}