import 'package:flutter/material.dart';
import 'database_helper.dart';
import 'main.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {

  List<Map<String, dynamic>> bills = [];

  @override
  void initState() {
    super.initState();
    loadBills();
  }

  Future<void> loadBills() async {

    final data = await DatabaseHelper.instance.getBills();

    print("Loaded Bills: $data"); // DEBUG

    setState(() {
      bills = data;
    });
  }

  void confirmDelete(int billId) {

    showDialog(
      context: context,
      builder: (context) {

        return AlertDialog(
          title: const Text("Delete Bill"),
          content: const Text("Are you sure you want to delete this bill?"),
          actions: [

            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text("Cancel"),
            ),

            TextButton(
              onPressed: () async {

                await DatabaseHelper.instance.deleteBill(billId);

                Navigator.pop(context);

                loadBills();

              },
              child: const Text("Delete", style: TextStyle(color: Colors.red)),
            ),

          ],
        );
      },
    );

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Bill History"),
      ),

      body: bills.isEmpty
          ? const Center(
        child: Text(
          "No Bills Saved",
          style: TextStyle(fontSize: 18),
        ),
      )

          : ListView.builder(
        itemCount: bills.length,
        itemBuilder: (context, index) {

          final bill = bills[index];

          return Card(
            margin: const EdgeInsets.all(8),
            child: ListTile(

              onTap: () async {
                print("Tapped bill");

                int billId = bill["id"] as int;

                final items = await DatabaseHelper.instance.getItems(billId);

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BillingScreen(
                      bill: bill,
                      items: items,
                    ),
                  ),
                );
              },

              title: Text(
                bill["name"] ?? "No Name",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),

              subtitle: Text(
                "₹${bill["total_amount"]} | ${bill["type"]}",
              ),

              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [

                  Text("${bill["total_weight"]} g"),

                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      confirmDelete(bill["id"]);
                    },
                  ),

                ],
              ),

            ),
          );
        },
      ),
    );
  }
}