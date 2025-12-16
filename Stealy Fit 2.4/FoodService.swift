//
//  FoodService.swift
//  Stealy Fit 2.4
//
//  Created by Auston Stealy on 9/14/25.
//

import Foundation

struct OFFProduct: Decodable {
    let code: String
    let product: Inner?
    struct Inner: Decodable {
        let product_name: String?
        let nutriments: [String: Double?]?
    }
}

struct USDAFdcItem: Decodable { let fdcId: Int; let description: String }
struct USDAFdcNutrients: Decodable {
    let foodNutrients: [Nutrient]
    struct Nutrient: Decodable { let nutrientName: String; let unitName: String; let value: Double? }
}

final class FoodService {
    static let shared = FoodService()
    private init() {}

    func fetchOFF(barcode: String) async throws -> OFFProduct? {
        guard let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(barcode).json") else { return nil }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try? JSONDecoder().decode(OFFProduct.self, from: data)
    }

    func searchUSDA(query: String, apiKey: String?) async throws -> [USDAFdcItem] {
        guard let key = apiKey,
              let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://api.nal.usda.gov/fdc/v1/foods/search?query=\(q)&pageSize=5&api_key=\(key)") else { return [] }
        struct Resp: Decodable { let foods: [USDAFdcItem] }
        let (data, _) = try await URLSession.shared.data(from: url)
        return (try? JSONDecoder().decode(Resp.self, from: data).foods) ?? []
    }

    func fetchUSDANutrients(fdcId: Int, apiKey: String) async throws -> USDAFdcNutrients? {
        guard let url = URL(string: "https://api.nal.usda.gov/fdc/v1/food/\(fdcId)?api_key=\(apiKey)") else { return nil }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try? JSONDecoder().decode(USDAFdcNutrients.self, from: data)
    }
}
