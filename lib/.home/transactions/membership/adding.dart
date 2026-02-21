import 'objects.dart';
import 'package:flutter/material.dart';
import '../../../courts/manageCourtFunctions/functions.dart';
import '../../../courts/courtVariables.dart';

class SelectAreaPage extends StatefulWidget {
  final MembershipDraft draft;

  const SelectAreaPage({
    super.key,
    required this.draft,
  });

  @override
  State<SelectAreaPage> createState() => _SelectAreaPageState();
}

class _SelectAreaPageState extends State<SelectAreaPage> {
  late Future<List<Area>> areasFuture;

  @override
  void initState() {
    super.initState();
    areasFuture = getFullAreaData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Select Area")),
      body: FutureBuilder<List<Area>>(
        future: areasFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          final areas = snapshot.data ?? [];

          if (areas.isEmpty) {
            return const Center(child: Text("No areas found"));
          }

          return ListView.builder(
            itemCount: areas.length,
            itemBuilder: (context, index) {
              final area = areas[index];

              return Card(
                margin: const EdgeInsets.all(12),
                child: ListTile(
                  leading: area.areaImageUrl != null
                      ? Image.network(
                          area.areaImageUrl!,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                        )
                      : const Icon(Icons.image),
                  title: Text(area.name ?? "No name"),
                  onTap: () {
                  widget.draft.areaId = area.id;
                  widget.draft.areaName = area.name;

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SelectDurationPage(
                        draft: widget.draft,
                        selectedArea: area, // 👈 pass full area
                      ),
                    ),
                  );
                },
                ),
              );
            },
          );
        },
      ),
    );
  }
}


class SelectDurationPage extends StatelessWidget {
  final MembershipDraft draft;
  final Area selectedArea;

  const SelectDurationPage({super.key, required this.draft, required this.selectedArea});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Select Duration")),
      body: Column(
        children: [
          ListTile(
            title: Text("Weekly"),
            onTap: () {
              draft.durationType = "weekly";
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SelectCourtPage(draft: draft, selectedArea: selectedArea),
                ),
              );
            },
          ),
          ListTile(
            title: Text("Monthly"),
            onTap: () {
              draft.durationType = "monthly";
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SelectCourtPage(draft: draft, selectedArea: selectedArea, ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class SelectCourtPage extends StatelessWidget {
  final MembershipDraft draft;
  final Area selectedArea;

  const SelectCourtPage({
    super.key,
    required this.draft,
    required this.selectedArea,
  });

  @override
  Widget build(BuildContext context) {
    final courts = selectedArea.courts;

    return Scaffold(
      appBar: AppBar(title: const Text("Select Court")),
      body: courts.isEmpty
          ? const Center(child: Text("No courts found"))
          : ListView.builder(
              itemCount: courts.length,
              itemBuilder: (context, index) {
                final court = courts[index];

                return ListTile(
                  title: Text(court.name ?? "Court"),
                  onTap: () {
                    draft.courtId = court.id;
                    draft.courtName = court.name;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            MembershipDetailsPage(draft: draft),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}

class MembershipDetailsPage extends StatefulWidget {
  final MembershipDraft draft;
  const MembershipDetailsPage({super.key, required this.draft});

  @override
  State<MembershipDetailsPage> createState() => _MembershipDetailsPageState();
}

class _MembershipDetailsPageState extends State<MembershipDetailsPage> {
  final nameController = TextEditingController();
  final priceController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Membership Details")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: "Membership Name"),
            ),
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: "Rate"),
            ),
            ElevatedButton(
              onPressed: () {
                widget.draft.name = nameController.text;
                widget.draft.price =
                    double.tryParse(priceController.text) ?? 0;

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddInclusionsPage(draft: widget.draft),
                  ),
                );
              },
              child: Text("Next"),
            )
          ],
        ),
      ),
    );
  }
}

class AddInclusionsPage extends StatefulWidget {
  final MembershipDraft draft;

  const AddInclusionsPage({
    super.key,
    required this.draft,
  });

  @override
  State<AddInclusionsPage> createState() => _AddInclusionsPageState();
}

class _AddInclusionsPageState extends State<AddInclusionsPage> {
  final nameController = TextEditingController();
  final qtyController = TextEditingController();

  void addInclusion() {
    final name = nameController.text.trim();
    final qty = int.tryParse(qtyController.text.trim()) ?? 1;

    if (name.isEmpty) return;

    widget.draft.inclusions.add({
      "name": name,
      "quantity": qty,
    });

    nameController.clear();
    qtyController.clear();

    setState(() {});
  }

  void removeInclusion(int index) {
    widget.draft.inclusions.removeAt(index);
    setState(() {});
  }

  void goToSummary() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MembershipSummaryPage(draft: widget.draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Inclusions"),
        actions: [
          TextButton(
            onPressed: goToSummary,
            child: const Text(
              "Skip",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: "Item Name",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 1,
                  child: TextField(
                    controller: qtyController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Qty",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: addInclusion,
                  child: const Text("Add"),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Expanded(
              child: widget.draft.inclusions.isEmpty
                  ? const Center(child: Text("No inclusions added"))
                  : ListView.builder(
                      itemCount: widget.draft.inclusions.length,
                      itemBuilder: (context, index) {
                        final item = widget.draft.inclusions[index];

                        return Card(
                          child: ListTile(
                            title: Text(item["name"]),
                            subtitle:
                                Text("Quantity: ${item["quantity"]}"),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => removeInclusion(index),
                            ),
                          ),
                        );
                      },
                    ),
            ),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: goToSummary,
                child: const Text("Continue to Summary"),
              ),
            )
          ],
        ),
      ),
    );
  }
}


class MembershipSummaryPage extends StatefulWidget {
  final MembershipDraft draft;

  const MembershipSummaryPage({super.key, required this.draft});

  @override
  State<MembershipSummaryPage> createState() =>
      _MembershipSummaryPageState();
}

class _MembershipSummaryPageState
    extends State<MembershipSummaryPage> {

  bool isLoading = false;

  Future<void> submit() async {
    setState(() => isLoading = true);

    final result = await widget.draft.submit();

    setState(() => isLoading = false);

    if (result["success"]) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Membership created successfully")),
      );

      Navigator.popUntil(context, (route) => route.isFirst);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result["message"])),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;

    return Scaffold(
      appBar: AppBar(title: const Text("Summary")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Text("Area: ${draft.areaName ?? "-"}"),
          Text("Court: ${draft.courtName ?? "-"}"),
            Text("Duration: ${draft.durationType}"),
            Text("Name: ${draft.name}"),
            Text("Price: ₱${draft.price}"),
            const SizedBox(height: 10),
            const Text("Inclusions:"),
            ...draft.inclusions.map(
              (e) => Text("- ${e['name']} x${e['quantity']}"),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isLoading ? null : submit,
                child: isLoading
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                      )
                    : const Text("Submit"),
              ),
            )
          ],
        ),
      ),
    );
  }
}