import 'dart:async';
import 'package:get/get.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../global/widgets/global_snackbar.dart';

class ReferralController extends GetxController {
  final RxBool isLoading = true.obs;
  final Rxn<ReferralDashboardModel> dashboard = Rxn<ReferralDashboardModel>();

  @override
  void onInit() {
    super.onInit();
    fetchDashboard();
  }

  Future<void> fetchDashboard() async {
    isLoading.value = true;
    await RESTExecutor(
      domain: 'referral',
      label: 'index',
      method: 'GET',
      successCallback: (res) {
        final data = res.data is Map && res.data.containsKey('data') ? res.data['data'] : res.data;
        if (data != null) {
          dashboard.value = ReferralDashboardModel.fromJson(data);
        }
      },
    ).execute();
    isLoading.value = false;
  }

  Future<void> claimReward() async {
    EasyLoading.show(status: 'Claiming reward...');
    await RESTExecutor(
      domain: 'referral',
      label: 'claim',
      method: 'POST',
      successCallback: (res) {
        EasyLoading.dismiss();
        SnackbarComponent.show(
          'Success',
          res.data?['message'] ?? 'Reward claimed successfully!',
          SnackbarStatusEnum.success,
        );
        fetchDashboard();
      },
      errorCallback: (err) {
        EasyLoading.dismiss();
        SnackbarComponent.show(
          'Error',
          err.error?['message'] ?? 'Failed to claim reward.',
          SnackbarStatusEnum.error,
        );
      },
    ).execute();
  }
}

class ReferralDashboardModel {
  final int claimableRewards;
  final int claimedReferrals;
  final String milestoneMessage;
  final int pendingReferrals;
  final String progressCount;
  final int progressPercentage;
  final int progressTarget;
  final String progressText;
  final String referralCode;
  final String referralLink;
  final List<ReferralRowModel> rows;
  final int successfulReferrals;
  final int totalReferrals;

  ReferralDashboardModel({
    required this.claimableRewards,
    required this.claimedReferrals,
    required this.milestoneMessage,
    required this.pendingReferrals,
    required this.progressCount,
    required this.progressPercentage,
    required this.progressTarget,
    required this.progressText,
    required this.referralCode,
    required this.referralLink,
    required this.rows,
    required this.successfulReferrals,
    required this.totalReferrals,
  });

  factory ReferralDashboardModel.fromJson(Map<String, dynamic> json) {
    var rowsList = json['rows'];
    List<ReferralRowModel> parsedRows = [];
    if (rowsList is List) {
      parsedRows = rowsList.map((i) => ReferralRowModel.fromJson(i)).toList();
    }

    return ReferralDashboardModel(
      claimableRewards: json['claimable_rewards'] ?? 0,
      claimedReferrals: json['claimed_referrals'] ?? 0,
      milestoneMessage: json['milestone_message'] ?? '',
      pendingReferrals: json['pending_referrals'] ?? 0,
      progressCount: json['progress_count']?.toString() ?? '0/0',
      progressPercentage: json['progress_percentage'] ?? 0,
      progressTarget: json['progress_target'] ?? 0,
      progressText: json['progress_text'] ?? '',
      referralCode: json['referral_code'] ?? '',
      referralLink: json['referral_link'] ?? '',
      rows: parsedRows,
      successfulReferrals: json['successful_referrals'] ?? 0,
      totalReferrals: json['total_referrals'] ?? 0,
    );
  }
}

class ReferralRowModel {
  final String name;
  final String email;
  final String status;
  final String date;

  ReferralRowModel({
    required this.name,
    required this.email,
    required this.status,
    required this.date,
  });

  factory ReferralRowModel.fromJson(Map<String, dynamic> json) => ReferralRowModel(
        name: json['name'] ?? '',
        email: json['email'] ?? '',
        status: json['status'] ?? '',
        date: json['date'] ?? '',
      );
}
