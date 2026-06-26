import 'package:flutter/material.dart';
import 'database_helper.dart';
import 'history_screen.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:esc_pos_printer/esc_pos_printer.dart';
import 'package:esc_pos_utils/esc_pos_utils.dart';
import 'purity_calculator.dart';

void main() {
  runApp(const BullionApp());
}

class BullionApp extends StatelessWidget {
  const BullionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Bullion Billing",
      theme: ThemeData(
        primarySwatch: Colors.amber,
      ),
      home: const BillingScreen(),
    );
  }
}

class BillingScreen extends StatefulWidget {

  final Map<String, dynamic>? bill;
  final List<Map<String, dynamic>>? items;

  const BillingScreen({
    super.key,
    this.bill,
    this.items,
  });

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {

  BlueThermalPrinter bluetooth = BlueThermalPrinter.instance;

  String mode = "PURCHASE";
  final nameController = TextEditingController();
  final mobileController = TextEditingController();
  List<Map<String, TextEditingController>> rows = [];

  final rateController = TextEditingController();
  double totalFine = 0;
  double totalWeight = 0;
  double avgPurity = 0;
  double totalAmount = 0;

  @override
  void initState() {
    super.initState();

    if (widget.bill != null) {

      nameController.text = widget.bill!["name"] ?? "";
      mobileController.text = widget.bill!["mobile"] ?? "";
      rateController.text = widget.bill!["rate"].toString();

      mode = widget.bill!["type"];

      rows.clear();

      for (var item in widget.items!) {

        rows.add({
          "weight": TextEditingController(text: item["weight"].toString()),
          "purity": TextEditingController(text: item["purity"].toString()),
          "fine": TextEditingController(text: item["fine"].toString()),
        });

      }

      calculate();

    } else {
      addRow();
    }
  }

  void addRow() {
    setState(() {

      rows.add({
        "weight": TextEditingController(),
        "purity": TextEditingController(),
        "fine": TextEditingController()
      });
    });
  }

  void calculate() {
    double tf = 0;
    double tw = 0;

    for (var row in rows) {
      double w = double.tryParse(row["weight"]!.text) ?? 0;
      double p = double.tryParse(row["purity"]!.text) ?? 0;

      double f = (w * p) / 100;

      row["fine"]!.text = f.toStringAsFixed(3);

      tf += f;
      tw += w;
    }

    double rate = double.tryParse(rateController.text) ?? 0;

    setState(() {
      totalFine = tf;
      totalWeight = tw;
      avgPurity = tw == 0 ? 0 : (tf / tw) * 100;
      totalAmount = tf * rate;
    });
  }

  void openPurityPopup(TextEditingController controller) {

    double value = double.tryParse(controller.text) ?? 0;

    showDialog(
      context: context,
      builder: (context) {

        return AlertDialog(
          title: const Text("Adjust Purity"),

          content: StatefulBuilder(
            builder: (context, setStatePopup) {

              void adjust(double val) {

                value = (value + val);

                setStatePopup(() {
                  controller.text = value.toStringAsFixed(3);
                });

                calculate(); // recalc bill
              }

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  Text(
                    value.toStringAsFixed(3),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [

                      ElevatedButton(
                        onPressed: () => adjust(0.05),
                        child: const Text("+0.05"),
                      ),

                      ElevatedButton(
                        onPressed: () => adjust(0.1),
                        child: const Text("+0.1"),
                      ),

                      ElevatedButton(
                        onPressed: () => adjust(0.2),
                        child: const Text("+0.2"),
                      ),

                      ElevatedButton(
                        onPressed: () => adjust(0.3),
                        child: const Text("+0.3"),
                      ),

                      ElevatedButton(
                        onPressed: () => adjust(0.4),
                        child: const Text("+0.4"),
                      ),

                      ElevatedButton(
                        onPressed: () => adjust(0.5),
                        child: const Text("+0.5"),
                      ),

                      ElevatedButton(
                        onPressed: () => adjust(-0.05),
                        child: const Text("-0.05"),
                      ),

                      ElevatedButton(
                        onPressed: () => adjust(-0.1),
                        child: const Text("-0.1"),
                      ),

                    ],
                  ),

                  const SizedBox(height: 15),

                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("OK"),
                  )

                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> printBill() async {

    List<BluetoothDevice> devices = await bluetooth.getBondedDevices();

    if (devices.isEmpty) {
      print("No bluetooth devices found");
      return;
    }

    BluetoothDevice printer = devices.first;

    await bluetooth.connect(printer);

    bluetooth.printCustom("BULLION BILL", 3, 1);
    bluetooth.printNewLine();

    bluetooth.printCustom("Customer: ${nameController.text}", 1, 0);
    bluetooth.printCustom("Mobile: ${mobileController.text}", 1, 0);
    bluetooth.printCustom("Type: $mode", 1, 0);

    bluetooth.printNewLine();

    for (var row in rows) {

      bluetooth.printLeftRight(
          row["weight"]!.text,
          row["fine"]!.text,
          1
      );

    }

    bluetooth.printNewLine();

    bluetooth.printCustom("Total Fine: $totalFine", 1, 0);
    bluetooth.printCustom("Total Amount: ₹$totalAmount", 2, 1);

    bluetooth.printNewLine();
    bluetooth.printNewLine();

  }

  Future<void> printWifiBill() async {

    const String printerIp = "192.168.1.7";   // your printer IP
    const int port = 9100;

    final profile = await CapabilityProfile.load();
    final printer = NetworkPrinter(PaperSize.mm80, profile); // IMPORTANT

    final result = await printer.connect(printerIp, port: port);

    if (result != PosPrintResult.success) {
      print("Printer connection failed");
      return;
    }

    printer.text(
      "ROUGH",
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );

    printer.text(
      "Bill No: 1",
      styles: const PosStyles(align: PosAlign.center),
    );

    printer.hr();

    printer.row([
      PosColumn(text: "Name: ${nameController.text}", width: 8),
      PosColumn(
          text: DateTime.now().toString().substring(0,10),
          width: 4,
          styles: const PosStyles(align: PosAlign.right)),
    ]);

    printer.text("Mobile: ${mobileController.text}");

    printer.hr();

    printer.text("Type: $mode");

    printer.hr();

    printer.row([
      PosColumn(text: "Sr", width: 1, styles: const PosStyles(bold: true)),
      PosColumn(text: "WT", width: 3, styles: const PosStyles(bold: true)),
      PosColumn(text: "Purity", width: 4, styles: const PosStyles(bold: true)),
      PosColumn(text: "Fine", width: 4, styles: const PosStyles(bold: true)),
    ]);

    printer.hr();

    int sr = 1;

    for (var row in rows) {

      String wt = row["weight"]!.text;
      String purity = double.parse(row["purity"]!.text).toStringAsFixed(2);
      String fine = double.parse(row["fine"]!.text).toStringAsFixed(3);

      printer.row([
        PosColumn(text: "$sr", width: 1),
        PosColumn(text: wt, width: 3),
        PosColumn(text: purity, width: 4),
        PosColumn(text: fine, width: 4),
      ]);

      sr++;
    }

    printer.hr();

    printer.text("Total Fine   : ${totalFine.toStringAsFixed(3)} g");
    printer.text("Total Weight : ${totalWeight.toStringAsFixed(3)} g");
    printer.text("Avg Purity   : ${avgPurity.toStringAsFixed(3)} %");

    printer.feed(1);

    printer.text("Rate : Rs ${rateController.text}");

    printer.text(
      "TOTAL : Rs ${totalAmount.toStringAsFixed(2)}",
      styles: const PosStyles(
        bold: true,
        height: PosTextSize.size2,
      ),
    );

    printer.hr();

    printer.feed(3);

    printer.cut();

    printer.disconnect();
  }

  Future<void> saveBill() async {

    final bill = {
      "name": nameController.text,
      "mobile": mobileController.text,
      "type": mode,
      "total_weight": totalWeight,
      "total_fine": totalFine,
      "rate": double.tryParse(rateController.text) ?? 0,
      "total_amount": totalAmount
    };

    int billId = await DatabaseHelper.instance.insertBill(bill);

    // Save each row item
    for (var row in rows) {

      double weight = double.tryParse(row["weight"]!.text) ?? 0;
      double purity = double.tryParse(row["purity"]!.text) ?? 0;
      double fine = double.tryParse(row["fine"]!.text) ?? 0;

      await DatabaseHelper.instance.insertItem({
        "bill_id": billId,
        "weight": weight,
        "purity": purity,
        "fine": fine
      });

    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Bill Saved")),
    );
  }

  Widget buildRow(int index) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: rows[index]["weight"],
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: "Weight"),
            onChanged: (v) => calculate(),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GestureDetector(
            onTap: () => openPurityPopup(rows[index]["purity"]!),
            child: AbsorbPointer(
              child: TextField(
                controller: rows[index]["purity"],
                decoration: const InputDecoration(labelText: "Purity"),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: rows[index]["fine"],
            readOnly: true,
            decoration: const InputDecoration(labelText: "Fine"),
          ),
        ),
      ],
    );
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Bullion Billing"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
        child: Column(
          children: [

            Text(
              "MODE: $mode",
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [

                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      mode = "PURCHASE";
                    });
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  child: const Text("PURCHASE"),
                ),

                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      mode = "SALES";
                    });
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  child: const Text("SALES"),
                ),

                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      mode = "EXCHANGE";
                    });
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                  child: const Text("EXCHANGE"),
                ),

              ],
            ),

            const SizedBox(height: 20),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: "Customer Name",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: mobileController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: "Mobile Number",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              height: 200,
              child: ListView.builder(
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  return buildRow(index);
                },
              ),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: addRow,
              child: const Text("Add Entry"),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: rateController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Rate"),
              onChanged: (v) => calculate(),
            ),

            const SizedBox(height: 20),

            Text("Total Weight: ${totalWeight.toStringAsFixed(3)}"),
            Text("Total Fine: ${totalFine.toStringAsFixed(3)}"),
            Text("Average Purity: ${avgPurity.toStringAsFixed(3)}"),
            Text("Total Amount: ₹${totalAmount.toStringAsFixed(2)}"),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: saveBill,
              child: const Text("SAVE BILL"),
            ),

            ElevatedButton(
              onPressed: printWifiBill,
              child: const Text("PRINT WIFI"),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const HistoryScreen(),
                  ),
                );
              },
              child: const Text("HISTORY"),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PurityCalculator(),
                  ),
                );
              },
              child: const Text("PURITY CALCULATOR"),
            ),

          ],
        ),
        ),
      ),
    );
  }
}