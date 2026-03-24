//
//  ContentView.swift
//  CoreImage9PersonSegmentation
//
//  Created by Quanpeng Yang on 3/24/26.
//

import SwiftUI
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins

struct ContentView: View {
    @State private var picture = UIImage(named: "person") ?? UIImage()

    var body: some View {
        VStack {
            Button("Change Background") {
                Task {
                    await detectPerson()
                }
            }
            .buttonStyle(.borderedProminent)

            Image(uiImage: picture)
                .resizable()
                .scaledToFit()
            
            Spacer()
        }
        .padding()
    }

    func detectPerson() async {
        // 1. Grab the images directly from Assets.xcassets
        guard let uiImage = UIImage(named: "person"),
              let cgImage = uiImage.cgImage,
              let bgUIImage = UIImage(named: "office") else {
            print("Could not find 'confused' or 'office' in Assets.")
            return
        }

        do {
            // 2. Setup the Request
            let request = GeneratePersonSegmentationRequest()
            request.qualityLevel = .accurate
            
            // 3. Perform the request using the CGImage from the Asset
            let observation = try await request.perform(on: cgImage)
            let maskCGImage = try observation.cgImage
            
            // 4. Prepare for CIImage processing
            let inputImage = CIImage(cgImage: cgImage)
            let backgroundCI = CIImage(image: bgUIImage)!
            var maskImage = CIImage(cgImage: maskCGImage)

            // 5. Scale the mask to match the original image size
            let scaleX = inputImage.extent.width / maskImage.extent.width
            let scaleY = inputImage.extent.height / maskImage.extent.height
            maskImage = maskImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))

            // 6. Blend using the Mask filter
            let filter = CIFilter.blendWithMask()
            filter.inputImage = inputImage
            filter.backgroundImage = backgroundCI
            filter.maskImage = maskImage

            // 7. Render and Update UI
            if let output = filter.outputImage {
                let context = CIContext()
                if let renderedCG = context.createCGImage(output, from: output.extent) {
                    // Update the @State variable on the main thread
                    await MainActor.run {
                        self.picture = UIImage(cgImage: renderedCG)
                    }
                }
            }
        } catch {
            print("Vision request failed: \(error)")
        }
    }
}
