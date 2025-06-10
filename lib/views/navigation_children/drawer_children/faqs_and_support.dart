import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/mixins/color_palette.dart';

class FAQCategory {
  final String category;
  final List<FAQItem> items;

  FAQCategory({
    required this.category,
    required this.items,
  });

  // Factory constructor to parse JSON
  factory FAQCategory.fromJson(Map<String, dynamic> json) {
    return FAQCategory(
      category: json['category'],
      items: (json['items'] as List)
          .map((item) => FAQItem.fromJson(item))
          .toList(),
    );
  }

  // Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'category': category,
      'items': items.map((item) => item.toJson()).toList(),
    };
  }
}

class FAQItem {
  final String question;
  final String answer;

  FAQItem({
    required this.question,
    required this.answer,
  });

  // Factory constructor to parse JSON
  factory FAQItem.fromJson(Map<String, dynamic> json) {
    return FAQItem(
      question: json['question'],
      answer: json['answer'],
    );
  }

  // Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'question': question,
      'answer': answer,
    };
  }
}

class FAQsAndSupportPage extends StatefulWidget {
  const FAQsAndSupportPage({super.key});

  @override
  State<FAQsAndSupportPage> createState() => _FAQsAndSupportPageState();
}

class _FAQsAndSupportPageState extends State<FAQsAndSupportPage>
    with ColorPalette {
  final TextEditingController _search = TextEditingController();
  List<FAQCategory> faqs = [];
  Future<List<FAQCategory>> loadFAQ() async {
    try {
      // Load the JSON file as a string
      final String jsonString = await rootBundle.loadString('faqs.json');

      // Decode the JSON string
      final List<dynamic> jsonData = jsonDecode(jsonString);

      // Convert JSON to a list of FAQCategory objects
      return jsonData.map((item) => FAQCategory.fromJson(item)).toList();
    } catch (e) {
      throw Exception('Error loading FAQ: $e');
    }
  }

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      faqs = await loadFAQ();

      if (mounted) setState(() {});
    });
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
  }

  FAQItem? selectedItem;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              color: orangePalette,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      "assets/images/vector_background.png",
                      fit: BoxFit.cover,
                      color: Colors.white.withOpacity(.5),
                    ),
                  ),
                  Column(
                    children: [
                      PreferredSize(
                        preferredSize: Size.fromHeight(56),
                        child: AppBar(
                          iconTheme: IconThemeData(color: Colors.white),
                          elevation: 0,
                          backgroundColor: Colors.transparent,
                          centerTitle: true,
                          title: Text(
                            "Help & Support",
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      )
                    ],
                  )
                ],
              ),
            ),
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Gap(20),
                      Text(
                        "F.A.Q",
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        "Frequently Asked Questions",
                        style: TextStyle(),
                      ),
                      // const Gap(20),
                      // TextField(
                      //   controller: _search,
                      //   decoration: InputDecoration(
                      //     hintText: "Search",
                      //     prefixIcon: Icon(
                      //       CupertinoIcons.search,
                      //     ),
                      //   ),
                      // ),
                      const Gap(20),
                      ListView.separated(
                        padding: const EdgeInsets.all(0),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemBuilder: (_, i) {
                          final FAQCategory category = faqs[i];
                          return GestureDetector(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "${i + 1}. ${category.category}",
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Gap(10),
                                ListView.separated(
                                  physics: const NeverScrollableScrollPhysics(),
                                  shrinkWrap: true,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 0),
                                  itemBuilder: (_, ii) {
                                    final FAQItem item = category.items[ii];
                                    return Column(
                                      children: [
                                        GestureDetector(
                                          onTap: () {
                                            if (selectedItem == item) {
                                              selectedItem = null;
                                            } else {
                                              selectedItem = item;
                                            }
                                            if (mounted) setState(() {});
                                          },
                                          child: Column(
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      "${ii + 1}. ${item.question}",
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                  ),
                                                  const Gap(10),
                                                  Icon(selectedItem == item
                                                      ? Icons.remove
                                                      : Icons.add)
                                                ],
                                              ),
                                              if (selectedItem == item) ...{
                                                const Gap(10),
                                                Text(
                                                  item.answer,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                )
                                              },
                                            ],
                                          ),
                                        )
                                      ],
                                    );
                                  },
                                  separatorBuilder: (_, ii) => const Gap(10),
                                  itemCount: category.items.length,
                                )
                              ],
                            ),
                          );
                        },
                        separatorBuilder: (_, i) => const Gap(20),
                        itemCount: faqs.length,
                      )
                    ],
                  ),
                ),
              ),
            ),
            const SafeArea(
                top: false,
                child: SizedBox(
                  height: 20,
                ))
          ],
        ),
      ),
    );
  }
}
