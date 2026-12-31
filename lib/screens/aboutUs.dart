import 'package:flutter/material.dart';
import '../services/app_theme.dart';

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: Icon(Icons.home),
            onPressed: () => Navigator.pushNamed(context, '/home'),
          ),
        ],
        title: Text("About Us"),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            AboutItem(
              imagePath: 'assets/joshua.png',
              title: 'Main Programmer',
              description:
                  'Leads the overall system development while actively collaborating with the team in planning, debugging, interface improvements, and feature implementation. Helps ensure that both technical performance and team coordination stay aligned throughout the project.',
            ),

            SizedBox(height: 16),

            AboutItem(
              imagePath: 'assets/reinar.png',
              title: 'Dcoumentation and Research',
              description:
                  'Handles project documentation, research, and organization while also contributing ideas, revisions, and coordination during development. Helps maintain clear communication and structured progress across the team.',
            ),

            SizedBox(height: 16),

            AboutItem(
              imagePath: 'assets/carl.png',
              title: 'UI & Design',
              description:
                  'Focuses on creating clean and user-friendly interfaces while collaborating with the team on functionality, usability, and overall user experience. Helps shape both the visual design and the practical flow of the application.',
            ),

            SizedBox(height: 16),

            AboutItem(
              imagePath: 'assets/gerald.png',
              title: 'Programmer',
              description:
                  'Contributes to coding, testing, troubleshooting, and system improvements while working closely with the entire team. Supports different parts of development to help create a smooth, reliable, and functional application experience.',
            ),
          ],
        ),
      ),
    );
  }
}

class AboutItem extends StatelessWidget {
  final String imagePath;
  final String title;
  final String description;

  const AboutItem({
    super.key,
    required this.imagePath,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Responsive layout for small screens
        bool isSmallScreen = constraints.maxWidth < 400;

        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),

          child: isSmallScreen
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Image
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: AppColors.surface,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          imagePath,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),

                    SizedBox(height: 12),

                    // Text
                    Column(
                      children: [
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        SizedBox(height: 8),

                        Text(
                          description,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.ink,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ],
                )

              // Normal layout for larger screens
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: AppColors.surface,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          imagePath,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),

                    SizedBox(width: 16),

                    // Text
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          SizedBox(height: 8),

                          Text(
                            description,
                            softWrap: true,
                            overflow: TextOverflow.visible,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.ink,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}