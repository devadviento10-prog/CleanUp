import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class EditAccCleaner extends StatefulWidget {

  final String name;
  final String email;
  final String phone;
  final String image;

  const EditAccCleaner({
    super.key,
    required this.name,
    required this.email,
    required this.phone,
    required this.image,
  });

  @override
  State<EditAccCleaner> createState() => _EditAccCleanerState();
}

class _EditAccCleanerState extends State<EditAccCleaner> {

  late TextEditingController nameController;
  late TextEditingController emailController;
  late TextEditingController phoneController;

  String imagePath = "";

  final ImagePicker picker = ImagePicker();

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(text: widget.name);
    emailController = TextEditingController(text: widget.email);
    phoneController = TextEditingController(text: widget.phone);

    imagePath = widget.image;
  }

  Future pickImage() async {

    final XFile? picked =
        await picker.pickImage(source: ImageSource.gallery);

    if(picked != null){
      setState(() {
        imagePath = picked.path;
      });
    }

  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: Colors.grey[200],

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),

              const SizedBox(height: 10),

              Center(
                child: Stack(
                  children: [

                    CircleAvatar(
                      radius: 60,
                      backgroundImage: imagePath.startsWith("http")
                          ? NetworkImage(imagePath)
                          : FileImage(File(imagePath)) as ImageProvider,
                    ),

                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: pickImage,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            size: 18,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),

                  ],
                ),
              ),

              const SizedBox(height: 40),

              const Text(
                "Name",
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),

              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  border: UnderlineInputBorder(),
                ),
              ),

              const SizedBox(height: 25),

              const Text(
                "Email",
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),

              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  border: UnderlineInputBorder(),
                ),
              ),

              const SizedBox(height: 25),

              const Text(
                "Phone",
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),

              TextField(
                controller: phoneController,
                decoration: const InputDecoration(
                  border: UnderlineInputBorder(),
                ),
              ),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {

                    Navigator.pop(context, {
                      'name': nameController.text,
                      'email': emailController.text,
                      'phone': phoneController.text,
                      'image': imagePath,
                    });

                  },

                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),

                  child: const Text(
                    "Update",
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),

              const SizedBox(height: 20),

            ],
          ),
        ),
      ),
    );
  }
}