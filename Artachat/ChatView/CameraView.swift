//
//  CameraView.swift
//  Artachat
//
//  Created by Arta Koroushnia on 2019-11-28.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit
import Photos

class CameraView: UIView, AVCapturePhotoCaptureDelegate{
    
    
    var flashBtn: UIButton!
    var dismissBtn: UIButton!
    var useBtn: UIButton!
    var saveToCameraRollBtn: UIButton!
    var retakeBtn: UIButton!
    var captureBtn: UIButton!
    var rotateBtn: UIButton!
    var captureSession: AVCaptureSession?
    var videoPreviewLayer: AVCaptureVideoPreviewLayer?
    var output: AVCapturePhotoOutput?
    var frontCamera: AVCaptureDevice?
    var rearCamera: AVCaptureDevice?
    var currentCameraPosition: CameraPosition?
    var frontCameraInput: AVCaptureDeviceInput?
    var rearCameraInput: AVCaptureDeviceInput?
    var flashMode = AVCaptureDevice.FlashMode.off
    var photoCaptureCompletionBlock: ((UIImage?, Error?) -> Void)?
    var camPos = "Back"
    let minimumZoom: CGFloat = 1.0
    let maximumZoom: CGFloat = 3.0
    var lastZoomFactor: CGFloat = 1.0
    var selectedImage: UIImage?
    let configuration = UIImage.SymbolConfiguration.init(pointSize: 22, weight: UIImage.SymbolWeight.black, scale: UIImage.SymbolScale.large)


    enum CameraControllerError: Swift.Error {
        case captureSessionAlreadyRunning
        case captureSessionIsMissing
        case inputsAreInvalid
        case invalidOperation
        case noCamerasAvailable
        case unknown
    }
    
    public enum CameraPosition {
        case front
        case rear
    }
    
    lazy var pincher: UIPinchGestureRecognizer = {[unowned self] in
        let pincher = UIPinchGestureRecognizer()
        pincher.addTarget(self, action: #selector(zoomCamera(_:)))
        return pincher
    }()
    
    lazy var doubleTapGesture: UITapGestureRecognizer = {[unowned self] in
        let gesture = UITapGestureRecognizer()
        gesture.numberOfTapsRequired = 2
        gesture.numberOfTouchesRequired = 1
        gesture.addTarget(self, action: #selector(rotateCamera(_:)))
        return gesture
    }()
    
    lazy var cameraMenuBarView: UIView = {
        guard let statusBarBeight = UIApplication.shared.windows.first?.windowScene?.statusBarManager?.statusBarFrame.height else{return UIView()}
        let view = UIView.init(frame: CGRect(x: 0, y: statusBarBeight, width: frame.width, height: 60))
        view.backgroundColor = UIColor.clear
        dismissBtn = UIButton.init(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
        dismissBtn?.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        dismissBtn?.tintColor = UIColor.white
        dismissBtn?.setImage(UIImage.init(systemName: "chevron.up"), for: .normal)
        dismissBtn?.setRadiusWithShadow()
        dismissBtn?.center.x = view.center.x
        view.addSubview(dismissBtn)
        view.isHidden = true
        return view
    }()
    
    
    lazy var bottomBar: UIView = {
        let view = UIView.init(frame: CGRect(x: 0, y: frame.height - 90, width: frame.width, height: 120))
        view.center.x = center.x
        view.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        view.addSubview(bottomMenuBar)
        return view
    }()
    
    lazy var bottomMenuBar: UIView = {[unowned self] in
        let view = UIView.init(frame: CGRect(x: 0, y: 10, width: frame.width, height: 80))
        //Rotate Camera Button
        rotateBtn = UIButton.init(frame: CGRect(x: 0, y: 10, width: 80, height: 80))
        rotateBtn.center.y = view.center.y
        rotateBtn.center.x = (view.frame.width / 3) / 2
        rotateBtn.tintColor = UIColor.white
        rotateBtn.setImage(UIImage.init(systemName: "camera.rotate.fill"), for: .normal)
        rotateBtn.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        rotateBtn.addTarget(self, action: #selector(rotateCamera(_:)), for: .touchUpInside)
        view.addSubview(rotateBtn)
        //Capture Photo Button
        captureBtn = UIButton.init(frame: CGRect(x: 0, y: 10, width: 80, height: 80))
        captureBtn.layer.cornerRadius = captureBtn.frame.height / 2
        captureBtn.clipsToBounds = true
        captureBtn.center.x = view.center.x
        captureBtn.layer.borderWidth = 10
        captureBtn.layer.borderColor = UIColor(named: "LoadingColor")?.cgColor
        captureBtn.addTarget(self, action: #selector(takePicture(_:)), for: .touchUpInside)
        view.addSubview(captureBtn)
        //Flash Button
        flashBtn = UIButton.init(frame: CGRect(x: 0, y: 10, width: 80, height: 80))
        flashBtn.center.y = view.center.y
        flashBtn.center.x = view.frame.width - ((view.frame.width / 3) / 2)
        flashBtn.tintColor = UIColor.white
        flashBtn.setImage(UIImage.init(systemName: "bolt.slash.fill"), for: .normal)
        flashBtn.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        flashBtn.addTarget(self, action: #selector(changeFlash(_:)), for: .touchUpInside)
        view.addSubview(flashBtn)
        return view
    }()
    
    lazy var displayImage: UIImageView = {[unowned self] in
        
        let imageView = UIImageView.init(frame: frame)
        imageView.backgroundColor = .black
        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
        imageView.isUserInteractionEnabled = true
        guard let insets = superview?.safeAreaInsets else { return imageView}
        //Retake Button
        retakeBtn = UIButton.init(frame: CGRect(x: 0, y: insets.top + 5, width: 60, height: 60))
        retakeBtn.tintColor = UIColor.white
        retakeBtn.setImage(UIImage.init(systemName: "xmark"), for: .normal)
        retakeBtn.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        retakeBtn.addTarget(self, action: #selector(retakeImage(_:)), for: .touchUpInside)
        retakeBtn.center.x = 40

        retakeBtn.setRadiusWithShadow()
        imageView.addSubview(retakeBtn)
        //Use Image Button
        useBtn = UIButton.init(frame: CGRect(x: 0, y: imageView.frame.maxY - insets.bottom - 75, width: 60, height: 60))
        useBtn.tintColor = .cyan
        useBtn.setImage(UIImage.init(named: "SendIcon"), for: .normal)
        useBtn.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        addUseImageButtonTarget()
        useBtn.backgroundColor = .systemBackground
        useBtn.layer.borderColor = UIColor.cyan.cgColor
        useBtn.layer.borderWidth = 2
        useBtn.layer.cornerRadius = useBtn.frame.height / 2
        useBtn.clipsToBounds = true
        useBtn.setRadiusWithShadow()
        useBtn.center.x = imageView.frame.width - 40
        useBtn.accessibilityIdentifier = "CameraSendBtn"
        imageView.addSubview(useBtn)
        //Save To Camera Roll
        saveToCameraRollBtn = UIButton.init(frame: CGRect(x: 0, y: frame.height - insets.bottom - 75, width: 60, height: 60))
        saveToCameraRollBtn.center.x = 40
        saveToCameraRollBtn.tintColor = UIColor.white
        saveToCameraRollBtn.setImage(UIImage.init(systemName: "square.and.arrow.down.fill"), for: .normal)
        saveToCameraRollBtn.setRadiusWithShadow()
        saveToCameraRollBtn.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        saveToCameraRollBtn.addTarget(self, action: #selector(saveToCameraRoll(_:)), for: .touchUpInside)
        imageView.addSubview(saveToCameraRollBtn)
        //Safe Area Overlay View
        return imageView
    }()
    
    func setUpCam(){
        prepare {(error) in
            if let error = error {
                print(error)
            }
            try? self.displayPreview(on: self)
        }
    }
    
    @objc func rotateCamera(_ sender: Any){
           do {
               try rotateCameraViews()
           }
           catch {
               print(error)
           }
       }
       
       @objc func saveToCameraRoll(_ sender: UIButton){
           guard let image = displayImage.image else{return}
           PHPhotoLibrary.shared().performChanges({
               PHAssetChangeRequest.creationRequestForAsset(from: image)
           }, completionHandler: { success, error in
               if success {
                   // Saved successfully!
                   DispatchQueue.main.async {
                       //activity.stopAnimating()
                       //activity.removeFromSuperview()
                       //self.hideBtn(sender, shown: false)
                   }
               }
               else if error != nil {
                   // Save photo failed with error
                   print(error?.localizedDescription ?? "")
               }
               else {
                   // Save photo failed with no error
               }
           })
       }
       
       @objc func retakeImage(_ sender: UIButton){
           self.resetDisplayImage()
           self.setUpCam()
       }
       
       func rotateCameraViews() throws {
            guard let currentCameraPosition = currentCameraPosition, let captureSession = captureSession, captureSession.isRunning else {
               throw CameraControllerError.captureSessionIsMissing }
            captureSession.beginConfiguration()
            func rotateCameraToFront() throws {
                self.frontCameraInput = try AVCaptureDeviceInput(device: frontCamera!)
                captureSession.removeInput(rearCameraInput!)
                if captureSession.canAddInput(frontCameraInput!) {
                    captureSession.addInput(frontCameraInput!)
                    self.currentCameraPosition = .front
                }
                else { throw CameraView.CameraControllerError.invalidOperation }
            }
            func rotateCameraToRear() throws {
                self.rearCameraInput = try AVCaptureDeviceInput(device: rearCamera!)
                captureSession.removeInput(frontCameraInput!)
                if captureSession.canAddInput(rearCameraInput!) {
                    captureSession.addInput(rearCameraInput!)
                    self.currentCameraPosition = .rear
                }
                else { throw CameraView.CameraControllerError.invalidOperation }
            }
            switch currentCameraPosition {
            case .front:
                self.camPos = "Back"
                try rotateCameraToRear()
            case .rear:
                self.camPos = "Front"
                try rotateCameraToFront()
            }
            captureSession.commitConfiguration()
       }
       
       @objc func changeFlash(_ sender: UIButton){
           guard let camPos = self.currentCameraPosition else{return}
           switch camPos{
           case .front:
               switch self.frontCamera?.hasFlash{
               case true:
                   if self.flashMode == .on {
                       self.flashMode = .off
                       sender.setImage(UIImage.init(systemName: "bolt.slash.fill"), for: .normal)
                   }
                   else if self.flashMode == .off{
                       self.flashMode = .on
                       sender.setImage(UIImage.init(systemName: "bolt.fill"), for: .normal)
                   }
               default:
                   return
               }
           case .rear:
               if self.flashMode == .on {
                   self.flashMode = .off
                   sender.setImage(UIImage.init(systemName: "bolt.slash.fill"), for: .normal)
               }
               else if self.flashMode == .off{
                   self.flashMode = .on
                   sender.setImage(UIImage.init(systemName: "bolt.fill"), for: .normal)
               }
           }
    }
    
    func displayPreview(on view: UIView) throws {
        guard let captureSession = self.captureSession, self.captureSession?.isRunning ?? false else {
            
            throw CameraControllerError.captureSessionIsMissing }
        self.videoPreviewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        self.videoPreviewLayer?.videoGravity = AVLayerVideoGravity.resizeAspectFill
        self.videoPreviewLayer?.connection?.videoOrientation = .portrait
        view.layer.insertSublayer(self.videoPreviewLayer!, at: 0)
        self.videoPreviewLayer?.frame = view.layer.bounds
    }
    
    func prepare(completionHandler: @escaping (Error?) -> Void) {
        func createCaptureSession() { self.captureSession = AVCaptureSession() }
        func configureCaptureDevices() throws {
            let session = AVCaptureDevice.DiscoverySession(deviceTypes: [.builtInDualCamera, .builtInDualWideCamera, .builtInTelephotoCamera, .builtInTripleCamera, .builtInTrueDepthCamera, .builtInUltraWideCamera, .builtInWideAngleCamera], mediaType: AVMediaType.video, position: .unspecified)
            let cameras = (session.devices.compactMap { $0 })
            for camera in cameras {
                if camera.position == .front {
                    self.frontCamera = camera
                }
                if camera.position == .back {
                    self.rearCamera = camera
                    
                    try camera.lockForConfiguration()
                    camera.focusMode = .continuousAutoFocus
                    camera.unlockForConfiguration()
                }
            }
        }
        func configureDeviceInputs() throws {
            guard let captureSession = self.captureSession else {throw CameraControllerError.captureSessionIsMissing}
            if(self.camPos == "Back"){
                let rearCamera = self.rearCamera
                self.rearCameraInput = try AVCaptureDeviceInput(device: rearCamera!)
                if captureSession.canAddInput(self.rearCameraInput!) { captureSession.addInput(self.rearCameraInput!)
                }
                self.currentCameraPosition = .rear
            }
            else if(camPos == "Front"){
                let frontCamera = self.frontCamera
                    self.frontCameraInput = try AVCaptureDeviceInput(device: frontCamera!)
                    if captureSession.canAddInput(self.frontCameraInput!) { captureSession.addInput(self.frontCameraInput!) }
                    else { throw CameraControllerError.inputsAreInvalid }
                    self.currentCameraPosition = .front
            }
            else { throw CameraControllerError.noCamerasAvailable }
        }
        func configurePhotoOutput() throws {
            
            guard let captureSession = self.captureSession else {throw CameraControllerError.captureSessionIsMissing }
            self.output = AVCapturePhotoOutput()
            self.output!.setPreparedPhotoSettingsArray([AVCapturePhotoSettings(format: [AVVideoCodecKey : AVVideoCodecType.jpeg])], completionHandler: nil)
            if captureSession.canAddOutput(self.output!) { captureSession.addOutput(self.output!) }
            if(!(self.captureSession?.isRunning)!){
                DispatchQueue.global(qos: .background).sync {
                    self.captureSession?.startRunning()
                }
            }
        }
        DispatchQueue(label: "prepare").async {
            do {
                createCaptureSession()
                try configureCaptureDevices()
                try configureDeviceInputs()
                try configurePhotoOutput()
            }
            catch {
                DispatchQueue.main.async {
                    completionHandler(error)
                }
                return
            }
            DispatchQueue.main.async {
                completionHandler(nil)
            }
        }
    }
    
    func addUseImageButtonTarget(){
        if let chatVC = self.superview?.getViewController() as? ChatVC{
            self.useBtn.addTarget(chatVC, action: #selector(chatVC.useImage(_:)), for: .touchUpInside)
        }
    }
    
    func capture(image: UIImage?){
        self.addSubview(displayImage)
        self.displayImage.alpha = 0.0
        self.displayImage.image = image
        //self.displayImage.backgroundColor = image?.averageColor
        UIView.animate(withDuration: 0.2, animations: {
            self.displayImage.alpha = 1.0
        }, completion: { finished in
            self.bottomBar.isHidden = true
        })
    }
    
    @objc func zoomCamera(_ sender: UIPinchGestureRecognizer) {
        guard let device = rearCameraInput?.device else { return }
        func minMaxZoom(_ factor: CGFloat) -> CGFloat {
            return min(min(max(factor, minimumZoom), maximumZoom), device.activeFormat.videoMaxZoomFactor)
        }
        func update(scale factor: CGFloat) {
            do {
                try device.lockForConfiguration()
                defer { device.unlockForConfiguration() }
                device.videoZoomFactor = factor
            } catch {
                print("\(error.localizedDescription)")
            }
        }
        let newScaleFactor = minMaxZoom(sender.scale * lastZoomFactor)
        switch sender.state {
        case .began: fallthrough
        case .changed: update(scale: newScaleFactor)
        case .ended:
            lastZoomFactor = minMaxZoom(newScaleFactor)
            update(scale: lastZoomFactor)
        default: break
        }
    }
    
    @objc func takePicture(_ sender: UIButton){
        let settings = AVCapturePhotoSettings()
        settings.flashMode = flashMode
        if captureSession?.isRunning ?? false{
            output?.capturePhoto(with: settings, delegate: self)
        }
    }
    
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let data = photo.fileDataRepresentation(){
            if let image = UIImage.init(data: data)?.sd_resizedImage(with: displayImage.frame.size, scaleMode: .aspectFill){
                self.add(image: image)
            }
        }
    }
    
    func add(image: UIImage){
        captureSession?.removeInput((captureSession?.inputs.first)!)
        videoPreviewLayer?.removeFromSuperlayer()
        if let chatVC = self.getViewController() as? ChatVC{
            chatVC.isStatusBarHidden = true
            chatVC.setNeedsStatusBarAppearanceUpdate()
        }
        DispatchQueue.global(qos: .background).sync {
            self.captureSession?.stopRunning()
        }
        switch camPos{
        case "Front":
            let image = UIImage.init(cgImage: image.cgImage!, scale: image.scale, orientation: .upMirrored)
            self.selectedImage = image
            capture(image: image)
        default:
            self.selectedImage = image
            capture(image: image)
        }
    }
    
    func resetDisplayImage(){
        self.displayImage.removeFromSuperview()
        self.bottomBar.isHidden = false
        if let chatVC = self.getViewController() as? ChatVC{
            chatVC.isStatusBarHidden = false
            chatVC.setNeedsStatusBarAppearanceUpdate()
        }
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        self.backgroundColor = .black
        self.addSubview(cameraMenuBarView)
        self.addSubview(bottomBar)
        self.addGestureRecognizer(pincher)
        self.addGestureRecognizer(doubleTapGesture)
    }
    
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func layoutSubviews() {
        
        
    }
    
}

extension UIImage {
    var averageColor: UIColor? {
        guard let inputImage = CIImage(image: self) else { return nil }
        let extentVector = CIVector(x: inputImage.extent.origin.x, y: inputImage.extent.origin.y, z: inputImage.extent.size.width, w: inputImage.extent.size.height)

        guard let filter = CIFilter(name: "CIAreaAverage", parameters: [kCIInputImageKey: inputImage, kCIInputExtentKey: extentVector]) else { return nil }
        guard let outputImage = filter.outputImage else { return nil }

        var bitmap = [UInt8](repeating: 0, count: 4)
        let context = CIContext(options: [.workingColorSpace: kCFNull ?? CFNull.self])
        context.render(outputImage, toBitmap: &bitmap, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBA8, colorSpace: nil)

        return UIColor(red: CGFloat(bitmap[0]) / 255, green: CGFloat(bitmap[1]) / 255, blue: CGFloat(bitmap[2]) / 255, alpha: CGFloat(bitmap[3]) / 255)
    }
}

extension UIImage {

    func croppedToRatio(ratio: CGFloat) -> UIImage? {
        let newImageWidth = size.height * ratio

        let cropRect = CGRect(x: ((size.width - newImageWidth) / 2.0) * scale,
                              y: 0.0,
                              width: newImageWidth * scale,
                              height: size.height * scale)

        guard let cgImage = cgImage else {
            return nil
        }
        guard let newCgImage = cgImage.cropping(to: cropRect) else {
            return nil
        }

        return UIImage(cgImage: newCgImage, scale: scale, orientation: imageOrientation)
    }
}
