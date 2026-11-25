class ReferralRewardRulesModel {
  final bool enabled;
  final double referrerReward;
  final double refereeReward;
  final String formattedReferrerReward;
  final String formattedRefereeReward;
  final String headline;
  final String subheadline;
  final String terms;

  ReferralRewardRulesModel({
    required this.enabled,
    required this.referrerReward,
    required this.refereeReward,
    required this.formattedReferrerReward,
    required this.formattedRefereeReward,
    required this.headline,
    required this.subheadline,
    required this.terms,
  });

  factory ReferralRewardRulesModel.fromJson(Map<String, dynamic> json) {
    return ReferralRewardRulesModel(
      enabled: json['enabled'] == true,
      referrerReward: (json['referrerReward'] as num?)?.toDouble() ?? 100.0,
      refereeReward: (json['refereeReward'] as num?)?.toDouble() ?? 50.0,
      formattedReferrerReward: json['formattedReferrerReward']?.toString() ?? '₹ 100',
      formattedRefereeReward: json['formattedRefereeReward']?.toString() ?? '₹ 50',
      headline: json['headline']?.toString() ?? 'Invite friends & earn rewards',
      subheadline: json['subheadline']?.toString() ?? 'Earn rewards when your friends sign up and take their first ride!',
      terms: json['terms']?.toString() ?? '',
    );
  }
}

class ReferralStepModel {
  final int step;
  final String title;
  final String description;

  ReferralStepModel({
    required this.step,
    required this.title,
    required this.description,
  });

  factory ReferralStepModel.fromJson(Map<String, dynamic> json) {
    return ReferralStepModel(
      step: (json['step'] as num?)?.toInt() ?? 1,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
    );
  }
}

class ReferralSummaryModel {
  final int totalInvited;
  final int successfulReferrals;
  final int pendingReferrals;
  final double totalEarned;
  final String formattedTotalEarned;
  final double pendingReward;
  final String formattedPendingReward;

  ReferralSummaryModel({
    required this.totalInvited,
    required this.successfulReferrals,
    required this.pendingReferrals,
    required this.totalEarned,
    required this.formattedTotalEarned,
    required this.pendingReward,
    required this.formattedPendingReward,
  });

  factory ReferralSummaryModel.fromJson(Map<String, dynamic> json) {
    return ReferralSummaryModel(
      totalInvited: (json['totalInvited'] as num?)?.toInt() ?? 0,
      successfulReferrals: (json['successfulReferrals'] as num?)?.toInt() ?? 0,
      pendingReferrals: (json['pendingReferrals'] as num?)?.toInt() ?? 0,
      totalEarned: (json['totalEarned'] as num?)?.toDouble() ?? 0.0,
      formattedTotalEarned: json['formattedTotalEarned']?.toString() ?? '₹ 0',
      pendingReward: (json['pendingReward'] as num?)?.toDouble() ?? 0.0,
      formattedPendingReward: json['formattedPendingReward']?.toString() ?? '₹ 0',
    );
  }
}

class ReferralItemModel {
  final String id;
  final String friendName;
  final String friendPhone;
  final String status;
  final String statusText;
  final double rewardAmount;
  final String formattedReward;
  final String date;
  final String? rewardCreditedAt;

  ReferralItemModel({
    required this.id,
    required this.friendName,
    required this.friendPhone,
    required this.status,
    required this.statusText,
    required this.rewardAmount,
    required this.formattedReward,
    required this.date,
    this.rewardCreditedAt,
  });

  factory ReferralItemModel.fromJson(Map<String, dynamic> json) {
    return ReferralItemModel(
      id: json['id']?.toString() ?? '',
      friendName: json['friendName']?.toString() ?? 'Friend',
      friendPhone: json['friendPhone']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      statusText: json['statusText']?.toString() ?? 'Pending',
      rewardAmount: (json['rewardAmount'] as num?)?.toDouble() ?? 0.0,
      formattedReward: json['formattedReward']?.toString() ?? '₹ 0',
      date: json['date']?.toString() ?? '',
      rewardCreditedAt: json['rewardCreditedAt']?.toString(),
    );
  }
}

class ReferralResponseModel {
  final String referralCode;
  final String referralLink;
  final String deepLink;
  final String shareText;
  final ReferralRewardRulesModel rewards;
  final List<ReferralStepModel> howItWorks;
  final ReferralSummaryModel summary;
  final List<ReferralItemModel> referrals;

  ReferralResponseModel({
    required this.referralCode,
    required this.referralLink,
    required this.deepLink,
    required this.shareText,
    required this.rewards,
    required this.howItWorks,
    required this.summary,
    required this.referrals,
  });

  factory ReferralResponseModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;

    final List stepsRaw = data['howItWorks'] is List ? data['howItWorks'] as List : [];
    final List refsRaw = data['referrals'] is List ? data['referrals'] as List : [];

    return ReferralResponseModel(
      referralCode: data['referralCode']?.toString() ?? data['code']?.toString() ?? 'RIDO7893',
      referralLink: data['referralLink']?.toString() ?? 'https://ridonova.in/refer',
      deepLink: data['deepLink']?.toString() ?? 'ridonova://referral',
      shareText: data['shareText']?.toString() ?? '',
      rewards: ReferralRewardRulesModel.fromJson(
        data['rewards'] is Map ? Map<String, dynamic>.from(data['rewards'] as Map) : {},
      ),
      howItWorks: stepsRaw
          .where((e) => e != null && e is Map)
          .map((e) => ReferralStepModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      summary: ReferralSummaryModel.fromJson(
        data['summary'] is Map ? Map<String, dynamic>.from(data['summary'] as Map) : {},
      ),
      referrals: refsRaw
          .where((e) => e != null && e is Map)
          .map((e) => ReferralItemModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

class ApplyReferralResponseModel {
  final String code;
  final bool isValid;
  final double discountAmount;
  final String formattedDiscount;
  final double referrerReward;
  final String message;

  ApplyReferralResponseModel({
    required this.code,
    required this.isValid,
    required this.discountAmount,
    required this.formattedDiscount,
    required this.referrerReward,
    required this.message,
  });

  factory ApplyReferralResponseModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    return ApplyReferralResponseModel(
      code: data['code']?.toString() ?? '',
      isValid: data['isValid'] == true || json['success'] == true,
      discountAmount: (data['discountAmount'] as num?)?.toDouble() ?? 50.0,
      formattedDiscount: data['formattedDiscount']?.toString() ?? '₹ 50',
      referrerReward: (data['referrerReward'] as num?)?.toDouble() ?? 100.0,
      message: data['message']?.toString() ?? json['message']?.toString() ?? 'Referral code applied successfully!',
    );
  }
}
