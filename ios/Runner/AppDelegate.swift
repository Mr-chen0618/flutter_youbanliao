import Flutter
import UIKit
import StoreKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterPluginRegistrant {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Flutter 3.35 的 Scene 隐式引擎在创建后通过此注册器绑定插件。
    // 此时不向尚未建立的 Scene 根控制器提前注册插件。
    pluginRegistrant = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func register(with registry: FlutterPluginRegistry) {
    GeneratedPluginRegistrant.register(with: registry)
    if let registrar = registry.registrar(forPlugin: "LocalApplePurchaseVerifier") {
      LocalApplePurchaseVerifier.register(with: registrar)
    }
  }
}

/// 直接查询 Apple 交易并要求 verified，不信任 Dart 回调状态或客户端解码的 JSON。
final class LocalApplePurchaseVerifier: NSObject, FlutterPlugin {
  @MainActor private var recentPurchases: [UInt64: VerificationResult<StoreKit.Transaction>] = [:]

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "youbanliao/apple_purchase_verification", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(LocalApplePurchaseVerifier(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard ["purchaseProduct", "verifyTransaction", "finishTransaction"].contains(call.method) else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard let args = call.arguments as? [String: Any],
      let productID = args["productId"] as? String else {
      result(FlutterError(code: "invalid_transaction", message: "交易信息不完整", details: nil))
      return
    }
    Task { @MainActor in
      if call.method == "purchaseProduct" {
        do {
          guard let token = args["accountToken"] as? String, let uuid = UUID(uuidString: token),
            let product = try await Product.products(for: [productID]).first,
            product.type == .consumable else {
            throw VerificationFailure.invalid
          }
          switch try await product.purchase(options: [.appAccountToken(uuid)]) {
          case .success(let verification):
            let id = verification.unsafePayloadValue.id
            if case .verified = verification {
              self.recentPurchases[id] = verification
            }
            result([
              "status": "purchased", "transactionId": String(id),
              "verificationData": verification.jwsRepresentation
            ])
          case .pending:
            result(["status": "pending"])
          case .userCancelled:
            result(["status": "canceled"])
          @unknown default:
            throw VerificationFailure.invalid
          }
        } catch {
          result(FlutterError(code: "purchase_start_failed", message: "无法发起苹果购买", details: nil))
        }
        return
      }
      guard let idString = args["transactionId"] as? String, let id = UInt64(idString) else {
        result(FlutterError(code: "invalid_transaction", message: "交易信息不完整", details: nil))
        return
      }
      if call.method == "finishTransaction" {
        do {
          if let verification = self.recentPurchases[id] {
            try await Self.finish(verification, productID: productID)
            self.recentPurchases.removeValue(forKey: id)
          } else {
            try await Self.finishUnfinished(id: id, productID: productID)
          }
          result(nil)
        } catch {
          result(FlutterError(code: "transaction_finish_failed", message: "无法结束苹果交易", details: nil))
        }
        return
      }
      do {
        // 直接复用本次原生购买结果，避免等待新交易进入历史序列。
        if let verification = self.recentPurchases[id],
          let verificationData = args["verificationData"] as? String,
          verification.jwsRepresentation == verificationData {
          result(try Self.checked(verification, productID: productID))
          return
        }
        // 新购回调到达时，交易可能尚未出现在 StoreKit 的查询结果中。
        for attempt in 0..<3 {
          if let verification = await Self.findTransaction(id: id) {
            let fields = try Self.checked(verification, productID: productID)
            self.recentPurchases[id] = verification
            result(fields)
            return
          }
          if attempt < 2 {
            try await Task.sleep(nanoseconds: 500_000_000 * UInt64(attempt + 1))
          }
        }
        result(FlutterError(code: "transaction_not_found", message: "未找到苹果交易，请重试", details: nil))
      } catch {
        result(FlutterError(code: "transaction_unverified", message: "苹果交易验证未通过", details: nil))
      }
    }
  }

  private static func findTransaction(id: UInt64) async -> VerificationResult<StoreKit.Transaction>? {
    for await verification in StoreKit.Transaction.unfinished {
      if verification.unsafePayloadValue.id == id { return verification }
    }
    for await verification in StoreKit.Transaction.all {
      if verification.unsafePayloadValue.id == id { return verification }
    }
    return nil
  }

  private static func finishUnfinished(id: UInt64, productID: String) async throws {
    // 消耗型交易可能已结束并从历史中消失。只结束仍在待处理队列中的交易。
    for await verification in StoreKit.Transaction.unfinished {
      guard verification.unsafePayloadValue.id == id else { continue }
      try await finish(verification, productID: productID)
      return
    }
  }

  private static func finish(
    _ verification: VerificationResult<StoreKit.Transaction>, productID: String
  ) async throws {
    guard case .verified(let transaction) = verification,
      transaction.productID == productID, transaction.productType == .consumable else {
      throw VerificationFailure.invalid
    }
    await transaction.finish()
  }

  private static func checked(
    _ verification: VerificationResult<StoreKit.Transaction>, productID: String
  ) throws -> [String: Any] {
    guard case .verified(let transaction) = verification,
      transaction.productID == productID, transaction.productType == .consumable,
      transaction.purchasedQuantity == 1, transaction.revocationDate == nil,
      let token = transaction.appAccountToken else {
      throw VerificationFailure.invalid
    }
    // 这里只读取已通过 StoreKit 验证的 JWS，不将解码本身当成验签。
    let parts = verification.jwsRepresentation.split(separator: ".")
    guard parts.count == 3 else { throw VerificationFailure.invalid }
    var payload = String(parts[1]).replacingOccurrences(of: "-", with: "+")
      .replacingOccurrences(of: "_", with: "/")
    payload += String(repeating: "=", count: (4 - payload.count % 4) % 4)
    guard let bytes = Data(base64Encoded: payload),
      let fields = try JSONSerialization.jsonObject(with: bytes) as? [String: Any],
      let bundleID = fields["bundleId"] as? String,
      bundleID == Bundle.main.bundleIdentifier,
      let environment = fields["environment"] as? String,
      ["Production", "Sandbox", "Xcode"].contains(environment) else {
      throw VerificationFailure.invalid
    }
    return [
      "transactionId": String(transaction.id), "productId": transaction.productID,
      "accountToken": token.uuidString.lowercased(), "environment": environment,
      "purchaseDateMs": Int64(transaction.purchaseDate.timeIntervalSince1970 * 1000)
    ]
  }

  private enum VerificationFailure: Error { case invalid }
}
