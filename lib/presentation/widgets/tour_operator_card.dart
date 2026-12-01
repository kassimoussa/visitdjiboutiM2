import 'package:flutter/material.dart';
import 'package:vd_gem/core/utils/responsive.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/models/tour_operator.dart';
import '../pages/tour_operator_detail_page.dart';
import '../../core/utils/l10n_helper.dart';

class TourOperatorCard extends StatelessWidget {
  final TourOperator operator;

  const TourOperatorCard({super.key, required this.operator});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TourOperatorDetailPage(operator: operator),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logo et nom
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8.r),
                    child: operator.logoUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: operator.logoUrl,
                            width: 48.w,
                            height: 48.h,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              width: 48.w,
                              height: 48.h,
                              color: Colors.grey[200],
                              child: const Icon(Icons.business, color: Colors.grey),
                            ),
                            errorWidget: (context, url, error) => Container(
                              width: 48.w,
                              height: 48.h,
                              color: Colors.grey[300],
                              child: const Icon(Icons.broken_image, color: Colors.grey),
                            ),
                          )
                        : Container(
                            width: 48.w,
                            height: 48.h,
                            color: Colors.grey[200],
                            child: const Icon(Icons.business, color: Colors.grey),
                          ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      operator.name,
                      style:  TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              // Description
              if (operator.description != null && operator.description!.isNotEmpty)
                Text(
                  operator.description!,
                  style: TextStyle(fontSize: 14.sp, color: Colors.grey[700]),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              SizedBox(height: 12.h),
              // Contact info
              if (operator.address != null && operator.address!.isNotEmpty)
                _buildContactInfo(Icons.location_on, operator.address!),
              if (operator.displayPhone != 'N/A')
                _buildContactInfo(Icons.phone, operator.displayPhone),
              if (operator.displayEmail != 'N/A')
                _buildContactInfo(Icons.email, operator.displayEmail),
              SizedBox(height: 8.h),
              
              // Action buttons
              Row(
                children: [
                  if (operator.displayPhone != 'N/A')
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _launchPhone(operator.displayPhone),
                        icon: const Icon(Icons.phone, size: 16),
                        label: Text(currentL10n(context).operatorCall),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3860F8),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  if (operator.displayPhone != 'N/A' && operator.website != null)
                    SizedBox(width: 8.w),
                  if (operator.website != null && operator.website!.isNotEmpty)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _launchWebsite(operator.website!),
                        icon: const Icon(Icons.language, size: 16),
                        label: Text(currentL10n(context).operatorWebsite),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF3860F8),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactInfo(IconData icon, String text) {
    return Padding(
      padding: Responsive.only(bottom: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13.sp, color: Colors.grey[700]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _launchPhone(String phone) async {
    final uri = Uri.parse('tel:$phone');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (e) {
      // Ignore errors silently
    }
  }

  void _launchWebsite(String website) async {
    final uri = Uri.parse(website);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      // Ignore errors silently
    }
  }
}
