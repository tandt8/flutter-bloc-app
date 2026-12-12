import 'package:equatable/equatable.dart';

enum EkycStatus { pending, verified, manualReview, rejected }

enum ComplianceDecision { clear, enhancedDueDiligence, blocked }

class EkycResult extends Equatable {
  const EkycResult({
    required this.verificationId,
    required this.fullName,
    required this.documentNumber,
    required this.countryCode,
    required this.livenessScore,
    required this.faceMatchScore,
    required this.status,
    required this.reasons,
  });

  final String verificationId;
  final String fullName;
  final String documentNumber;
  final String countryCode;
  final double livenessScore;
  final double faceMatchScore;
  final EkycStatus status;
  final List<String> reasons;

  @override
  List<Object?> get props => [
        verificationId,
        fullName,
        documentNumber,
        countryCode,
        livenessScore,
        faceMatchScore,
        status,
        reasons,
      ];
}

class ScreeningReport extends Equatable {
  const ScreeningReport({
    required this.caseId,
    required this.subjectName,
    required this.countryCode,
    required this.riskScore,
    required this.decision,
    required this.matchedLists,
  });

  final String caseId;
  final String subjectName;
  final String countryCode;
  final int riskScore;
  final ComplianceDecision decision;
  final List<String> matchedLists;

  @override
  List<Object?> get props => [
        caseId,
        subjectName,
        countryCode,
        riskScore,
        decision,
        matchedLists,
      ];
}

class EkycComplianceEngine {
  int _kycSeq = 100;
  int _amlSeq = 500;

  static const Set<String> _sanctionedNames = <String>{
    'ivan volkov',
    'viktor morozov',
    'shadow holdings',
  };

  static const Set<String> _pepKeywords = <String>{
    'minister',
    'senator',
    'governor',
    'ambassador',
  };

  static const Set<String> _highRiskCountries = <String>{'KP', 'IR', 'SY'};

  static final RegExp _docPattern = RegExp(r'^[A-Z0-9]{6,16}$');

  EkycResult verifyIdentity({
    required String fullName,
    required String documentNumber,
    required String countryCode,
    required double livenessScore,
    required double faceMatchScore,
  }) {
    final reasons = <String>[];
    final normalizedDoc = documentNumber.trim().toUpperCase();
    if (!_docPattern.hasMatch(normalizedDoc)) {
      reasons.add('Invalid ID/Passport format (6-16 alphanumeric chars)');
    }
    if (livenessScore < 0.80) {
      reasons.add('Liveness score below 0.80 threshold');
    }
    if (faceMatchScore < 0.82) {
      reasons.add('Face match confidence below 0.82 threshold');
    }

    final status = reasons.isEmpty
        ? EkycStatus.verified
        : (livenessScore < 0.55 || faceMatchScore < 0.55)
            ? EkycStatus.rejected
            : EkycStatus.manualReview;

    return EkycResult(
      verificationId: 'KYC-${++_kycSeq}',
      fullName: fullName.trim(),
      documentNumber: normalizedDoc,
      countryCode: countryCode.trim().toUpperCase(),
      livenessScore: livenessScore,
      faceMatchScore: faceMatchScore,
      status: status,
      reasons: reasons.isEmpty ? const ['Document & biometric checks passed'] : reasons,
    );
  }

  ScreeningReport screenCompliance({
    required String subjectName,
    required String countryCode,
    int annualVolumeUsd = 25000,
  }) {
    final lowerName = subjectName.trim().toLowerCase();
    final country = countryCode.trim().toUpperCase();
    final hits = <String>[];
    var score = 10;

    if (_sanctionedNames.any(lowerName.contains)) {
      hits.add('OFAC / UN Sanctions Watchlist');
      score += 80;
    }
    if (_highRiskCountries.contains(country)) {
      hits.add('FATF High-Risk Jurisdiction ($country)');
      score += 65;
    }
    if (_pepKeywords.any(lowerName.contains)) {
      hits.add('Global PEP Registry');
      score += 35;
    }
    if (annualVolumeUsd >= 100000) {
      hits.add('High-Value Transaction Monitoring');
      score += 20;
    }

    final clampedScore = score.clamp(0, 100);
    final decision = clampedScore >= 75
        ? ComplianceDecision.blocked
        : clampedScore >= 40
            ? ComplianceDecision.enhancedDueDiligence
            : ComplianceDecision.clear;

    return ScreeningReport(
      caseId: 'AML-${++_amlSeq}',
      subjectName: subjectName.trim(),
      countryCode: country,
      riskScore: clampedScore,
      decision: decision,
      matchedLists: hits.isEmpty ? const ['No watchlist matches'] : hits,
    );
  }
}
