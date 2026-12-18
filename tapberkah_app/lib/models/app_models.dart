class UserProfile {
  final String id;
  final String fullName;
  final String phone;
  final String passwordHash;
  final bool phoneVerified;
  final String referralCode;
  final String? referredByUserId;
  final String? referredByCode;
  final String avatarInitials;
  final DateTime createdAt;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.passwordHash,
    required this.phoneVerified,
    required this.referralCode,
    this.referredByUserId,
    this.referredByCode,
    required this.avatarInitials,
    required this.createdAt,
  });

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? passwordHash,
    bool? phoneVerified,
    String? avatarInitials,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      passwordHash: passwordHash ?? this.passwordHash,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      referralCode: referralCode,
      referredByUserId: referredByUserId,
      referredByCode: referredByCode,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'phone': phone,
        'passwordHash': passwordHash,
        'phoneVerified': phoneVerified,
        'referralCode': referralCode,
        'referredByUserId': referredByUserId,
        'referredByCode': referredByCode,
        'avatarInitials': avatarInitials,
        'createdAt': createdAt.toIso8601String(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as String,
        fullName: json['fullName'] as String,
        phone: json['phone'] as String,
        passwordHash: json['passwordHash'] as String,
        phoneVerified: json['phoneVerified'] as bool? ?? false,
        referralCode: json['referralCode'] as String,
        referredByUserId: json['referredByUserId'] as String?,
        referredByCode: json['referredByCode'] as String?,
        avatarInitials: json['avatarInitials'] as String? ?? 'TB',
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class MembershipPackage {
  final String id;
  final String name;
  final int price;
  final int dailyReward;
  final int dailyTapTarget;
  final int durationDays;
  final int withdrawDay;
  final bool isPopular;
  final String description;

  const MembershipPackage({
    required this.id,
    required this.name,
    required this.price,
    required this.dailyReward,
    required this.dailyTapTarget,
    required this.durationDays,
    required this.withdrawDay,
    required this.isPopular,
    required this.description,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'dailyReward': dailyReward,
        'dailyTapTarget': dailyTapTarget,
        'durationDays': durationDays,
        'withdrawDay': withdrawDay,
        'isPopular': isPopular,
        'description': description,
      };

  factory MembershipPackage.fromJson(Map<String, dynamic> json) => MembershipPackage(
        id: json['id'] as String,
        name: json['name'] as String,
        price: (json['price'] as num).toInt(),
        dailyReward: (json['dailyReward'] as num).toInt(),
        dailyTapTarget: (json['dailyTapTarget'] as num).toInt(),
        durationDays: (json['durationDays'] as num).toInt(),
        withdrawDay: (json['withdrawDay'] as num).toInt(),
        isPopular: json['isPopular'] as bool? ?? false,
        description: json['description'] as String? ?? '',
      );
}

class UserMembership {
  final String packageId;
  final String packageName;
  final DateTime startedAt;
  final DateTime expiresAt;

  const UserMembership({
    required this.packageId,
    required this.packageName,
    required this.startedAt,
    required this.expiresAt,
  });

  bool get isActive => expiresAt.isAfter(DateTime.now());

  int get remainingDays {
    final diff = expiresAt.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  Map<String, dynamic> toJson() => {
        'packageId': packageId,
        'packageName': packageName,
        'startedAt': startedAt.toIso8601String(),
        'expiresAt': expiresAt.toIso8601String(),
      };

  factory UserMembership.fromJson(Map<String, dynamic> json) => UserMembership(
        packageId: json['packageId'] as String,
        packageName: json['packageName'] as String,
        startedAt: DateTime.parse(json['startedAt'] as String),
        expiresAt: DateTime.parse(json['expiresAt'] as String),
      );
}

class WalletModel {
  final int rewardBalance;
  final int referralBalance;
  final int eventBalance;
  final int depositBalance;
  final int heldBalance;
  final int totalRewardEarned;

  const WalletModel({
    required this.rewardBalance,
    required this.referralBalance,
    required this.eventBalance,
    required this.depositBalance,
    required this.heldBalance,
    required this.totalRewardEarned,
  });

  int get withdrawableBalance => rewardBalance + referralBalance + eventBalance;
  int get totalAvailableBalance => rewardBalance + referralBalance + eventBalance + depositBalance;
  int get totalAllBalance => totalAvailableBalance + heldBalance;

  WalletModel copyWith({
    int? rewardBalance,
    int? referralBalance,
    int? eventBalance,
    int? depositBalance,
    int? heldBalance,
    int? totalRewardEarned,
  }) {
    return WalletModel(
      rewardBalance: rewardBalance ?? this.rewardBalance,
      referralBalance: referralBalance ?? this.referralBalance,
      eventBalance: eventBalance ?? this.eventBalance,
      depositBalance: depositBalance ?? this.depositBalance,
      heldBalance: heldBalance ?? this.heldBalance,
      totalRewardEarned: totalRewardEarned ?? this.totalRewardEarned,
    );
  }

  Map<String, dynamic> toJson() => {
        'rewardBalance': rewardBalance,
        'referralBalance': referralBalance,
        'eventBalance': eventBalance,
        'depositBalance': depositBalance,
        'heldBalance': heldBalance,
        'totalRewardEarned': totalRewardEarned,
      };

  factory WalletModel.fromJson(Map<String, dynamic> json) => WalletModel(
        rewardBalance: (json['rewardBalance'] as num).toInt(),
        referralBalance: (json['referralBalance'] as num).toInt(),
        eventBalance: (json['eventBalance'] as num).toInt(),
        depositBalance: (json['depositBalance'] as num).toInt(),
        heldBalance: (json['heldBalance'] as num).toInt(),
        totalRewardEarned: (json['totalRewardEarned'] as num).toInt(),
      );
}

class WalletTransaction {
  final String txCode;
  final String category; // reward, referral, event, deposit, withdraw, package
  final int amount;
  final String direction; // credit, debit
  final String status; // Pending, Approved, Rejected, Completed, Failed
  final String description;
  final DateTime createdAt;

  const WalletTransaction({
    required this.txCode,
    required this.category,
    required this.amount,
    required this.direction,
    required this.status,
    required this.description,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'txCode': txCode,
        'category': category,
        'amount': amount,
        'direction': direction,
        'status': status,
        'description': description,
        'createdAt': createdAt.toIso8601String(),
      };

  factory WalletTransaction.fromJson(Map<String, dynamic> json) => WalletTransaction(
        txCode: json['txCode'] as String,
        category: json['category'] as String,
        amount: (json['amount'] as num).toInt(),
        direction: json['direction'] as String,
        status: json['status'] as String,
        description: json['description'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class DailyMissionRecord {
  final String missionDate; // yyyy-MM-dd
  final int tapCount;
  final int targetTaps;
  final int rewardAmount;
  final bool isClaimed;
  final int streakCount;
  final DateTime? claimedAt;

  const DailyMissionRecord({
    required this.missionDate,
    required this.tapCount,
    required this.targetTaps,
    required this.rewardAmount,
    required this.isClaimed,
    required this.streakCount,
    this.claimedAt,
  });

  double get progress => targetTaps == 0 ? 0 : (tapCount / targetTaps).clamp(0.0, 1.0);
  bool get isTargetReached => tapCount >= targetTaps;

  DailyMissionRecord copyWith({
    int? tapCount,
    int? targetTaps,
    int? rewardAmount,
    bool? isClaimed,
    int? streakCount,
    DateTime? claimedAt,
  }) {
    return DailyMissionRecord(
      missionDate: missionDate,
      tapCount: tapCount ?? this.tapCount,
      targetTaps: targetTaps ?? this.targetTaps,
      rewardAmount: rewardAmount ?? this.rewardAmount,
      isClaimed: isClaimed ?? this.isClaimed,
      streakCount: streakCount ?? this.streakCount,
      claimedAt: claimedAt ?? this.claimedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'missionDate': missionDate,
        'tapCount': tapCount,
        'targetTaps': targetTaps,
        'rewardAmount': rewardAmount,
        'isClaimed': isClaimed,
        'streakCount': streakCount,
        'claimedAt': claimedAt?.toIso8601String(),
      };

  factory DailyMissionRecord.fromJson(Map<String, dynamic> json) => DailyMissionRecord(
        missionDate: json['missionDate'] as String,
        tapCount: (json['tapCount'] as num).toInt(),
        targetTaps: (json['targetTaps'] as num).toInt(),
        rewardAmount: (json['rewardAmount'] as num).toInt(),
        isClaimed: json['isClaimed'] as bool? ?? false,
        streakCount: (json['streakCount'] as num?)?.toInt() ?? 0,
        claimedAt: json['claimedAt'] != null ? DateTime.parse(json['claimedAt'] as String) : null,
      );
}

class QrisDeposit {
  final String txCode;
  final int amount;
  final String status; // Pending, Checking, Paid, Failed, Expired
  final String qrisPayload;
  final DateTime createdAt;
  final DateTime? paidAt;

  const QrisDeposit({
    required this.txCode,
    required this.amount,
    required this.status,
    required this.qrisPayload,
    required this.createdAt,
    this.paidAt,
  });

  QrisDeposit copyWith({String? status, DateTime? paidAt}) {
    return QrisDeposit(
      txCode: txCode,
      amount: amount,
      status: status ?? this.status,
      qrisPayload: qrisPayload,
      createdAt: createdAt,
      paidAt: paidAt ?? this.paidAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'txCode': txCode,
        'amount': amount,
        'status': status,
        'qrisPayload': qrisPayload,
        'createdAt': createdAt.toIso8601String(),
        'paidAt': paidAt?.toIso8601String(),
      };

  factory QrisDeposit.fromJson(Map<String, dynamic> json) => QrisDeposit(
        txCode: json['txCode'] as String,
        amount: (json['amount'] as num).toInt(),
        status: json['status'] as String,
        qrisPayload: json['qrisPayload'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        paidAt: json['paidAt'] != null ? DateTime.parse(json['paidAt'] as String) : null,
      );
}

class WithdrawRequest {
  final String txCode;
  final String packageName;
  final String sourceCategory; // reward, referral
  final int amount;
  final String destinationInfo;
  final String status; // Pending, Approved, Rejected, Completed
  final String weekKey;
  final DateTime createdAt;

  const WithdrawRequest({
    required this.txCode,
    required this.packageName,
    required this.sourceCategory,
    required this.amount,
    required this.destinationInfo,
    required this.status,
    required this.weekKey,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'txCode': txCode,
        'packageName': packageName,
        'sourceCategory': sourceCategory,
        'amount': amount,
        'destinationInfo': destinationInfo,
        'status': status,
        'weekKey': weekKey,
        'createdAt': createdAt.toIso8601String(),
      };

  factory WithdrawRequest.fromJson(Map<String, dynamic> json) => WithdrawRequest(
        txCode: json['txCode'] as String,
        packageName: json['packageName'] as String,
        sourceCategory: json['sourceCategory'] as String,
        amount: (json['amount'] as num).toInt(),
        destinationInfo: json['destinationInfo'] as String,
        status: json['status'] as String,
        weekKey: json['weekKey'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class EventTierRule {
  final int minDeposit;
  final double bonusPercent;

  const EventTierRule({
    required this.minDeposit,
    required this.bonusPercent,
  });

  Map<String, dynamic> toJson() => {
        'min': minDeposit,
        'percent': bonusPercent,
      };

  factory EventTierRule.fromJson(Map<String, dynamic> json) => EventTierRule(
        minDeposit: (json['min'] as num).toInt(),
        bonusPercent: (json['percent'] as num).toDouble(),
      );
}

class EventProgram {
  final String id;
  final String title;
  final String description;
  final String periodType; // weekly, monthly
  final int durationDays;
  final int minDeposit;
  final int totalPool;
  final int participantCount;
  final DateTime startDate;
  final DateTime endDate;

  const EventProgram({
    required this.id,
    required this.title,
    required this.description,
    required this.periodType,
    required this.durationDays,
    required this.minDeposit,
    required this.totalPool,
    required this.participantCount,
    required this.startDate,
    required this.endDate,
  });

  EventProgram copyWith({int? totalPool, int? participantCount}) {
    return EventProgram(
      id: id,
      title: title,
      description: description,
      periodType: periodType,
      durationDays: durationDays,
      minDeposit: minDeposit,
      totalPool: totalPool ?? this.totalPool,
      participantCount: participantCount ?? this.participantCount,
      startDate: startDate,
      endDate: endDate,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'periodType': periodType,
        'durationDays': durationDays,
        'minDeposit': minDeposit,
        'totalPool': totalPool,
        'participantCount': participantCount,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
      };

  factory EventProgram.fromJson(Map<String, dynamic> json) => EventProgram(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        periodType: json['periodType'] as String,
        durationDays: (json['durationDays'] as num).toInt(),
        minDeposit: (json['minDeposit'] as num).toInt(),
        totalPool: (json['totalPool'] as num).toInt(),
        participantCount: (json['participantCount'] as num).toInt(),
        startDate: DateTime.parse(json['startDate'] as String),
        endDate: DateTime.parse(json['endDate'] as String),
      );
}

class EventParticipation {
  final String txCode;
  final String eventId;
  final String eventTitle;
  final String periodType;
  final int principalAmount;
  final double bonusPercent;
  final int bonusAmount;
  final String status; // active, matured
  final DateTime maturityAt;
  final DateTime createdAt;

  const EventParticipation({
    required this.txCode,
    required this.eventId,
    required this.eventTitle,
    required this.periodType,
    required this.principalAmount,
    required this.bonusPercent,
    required this.bonusAmount,
    required this.status,
    required this.maturityAt,
    required this.createdAt,
  });

  int get totalReturn => principalAmount + bonusAmount;

  EventParticipation copyWith({String? status}) {
    return EventParticipation(
      txCode: txCode,
      eventId: eventId,
      eventTitle: eventTitle,
      periodType: periodType,
      principalAmount: principalAmount,
      bonusPercent: bonusPercent,
      bonusAmount: bonusAmount,
      status: status ?? this.status,
      maturityAt: maturityAt,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'txCode': txCode,
        'eventId': eventId,
        'eventTitle': eventTitle,
        'periodType': periodType,
        'principalAmount': principalAmount,
        'bonusPercent': bonusPercent,
        'bonusAmount': bonusAmount,
        'status': status,
        'maturityAt': maturityAt.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory EventParticipation.fromJson(Map<String, dynamic> json) => EventParticipation(
        txCode: json['txCode'] as String,
        eventId: json['eventId'] as String,
        eventTitle: json['eventTitle'] as String,
        periodType: json['periodType'] as String,
        principalAmount: (json['principalAmount'] as num).toInt(),
        bonusPercent: (json['bonusPercent'] as num).toDouble(),
        bonusAmount: (json['bonusAmount'] as num).toInt(),
        status: json['status'] as String,
        maturityAt: DateTime.parse(json['maturityAt'] as String),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class ReferralBonusRecord {
  final String txCode;
  final String referredName;
  final String packageName;
  final int packagePrice;
  final int bonusAmount;
  final DateTime createdAt;

  const ReferralBonusRecord({
    required this.txCode,
    required this.referredName,
    required this.packageName,
    required this.packagePrice,
    required this.bonusAmount,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'txCode': txCode,
        'referredName': referredName,
        'packageName': packageName,
        'packagePrice': packagePrice,
        'bonusAmount': bonusAmount,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ReferralBonusRecord.fromJson(Map<String, dynamic> json) => ReferralBonusRecord(
        txCode: json['txCode'] as String,
        referredName: json['referredName'] as String,
        packageName: json['packageName'] as String,
        packagePrice: (json['packagePrice'] as num).toInt(),
        bonusAmount: (json['bonusAmount'] as num).toInt(),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class AppAnnouncement {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;

  const AppAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppAnnouncement.fromJson(Map<String, dynamic> json) => AppAnnouncement(
        id: json['id'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class WithdrawRuleConfig {
  final int minAmount;
  final int maxAmount;
  final int diamondDay; // 1=Senin .. 5=Jumat
  final int referralBonusPercent;

  const WithdrawRuleConfig({
    this.minAmount = 10000,
    this.maxAmount = 500000,
    this.diamondDay = DateTime.friday,
    this.referralBonusPercent = 30,
  });
}
