//
//  ChatVC.swift
//  Artachat
//
//  Created by Arta Koroushnia on 2019-11-13.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import UIKit
import Firebase
import SDWebImage
import FirebaseFirestore
import Photos
import AVFoundation

class TextMessage: Equatable{
    
    static func == (lhs: TextMessage, rhs: TextMessage) -> Bool {
        return true
    }
    
    var uid = String()
    var message: String?
    var textID = String()
    var isPic: Bool
    var dp: UIImage?
    var fullname: String?
    var username: String?
    var timestamp = String()
    var dpID: String?
    var index: Int?
    var messageImg: UIImage?
    var aspectRatio: CGFloat?
    var estimatedHeight: CGFloat?
    var date: String?

    init(uid: String, message: String?, textID: String, isPic: Bool, dp: UIImage?, fullname: String?, username: String?, timestamp: String, dpID: String?, index: Int?, messageImg: UIImage?, aspectRatio: CGFloat?, estimatedHeight: CGFloat?, date: String?) {
        
        self.uid = uid
        self.message = message
        self.textID = textID
        self.isPic = isPic
        self.dp = dp
        self.fullname = fullname
        self.username = username
        self.timestamp = timestamp
        self.dpID = dpID
        self.index = index
        self.messageImg = messageImg
        self.aspectRatio = aspectRatio
        self.estimatedHeight = estimatedHeight
        self.date = date
        
    }
    
    convenience init(){
        self.init(uid: "", message: nil, textID: "", isPic: false, dp: nil, fullname: nil, username: nil, timestamp: "", dpID: nil, index: nil, messageImg: nil, aspectRatio: nil, estimatedHeight: nil, date: nil)
    }
}

class ChatVC: UIViewController, UITableViewDelegate, UITableViewDataSource, UITextViewDelegate, UICollectionViewDelegate, UICollectionViewDataSource, AVCapturePhotoCaptureDelegate {

    var chatInfo = GroupChat()
    var listener: ListenerRegistration?
    var downloadingProfiles = [String]()
    var downloader: SDWebImageDownloader? = SDWebImageDownloader.init(config: SDWebImageDownloaderConfig.default)
    var tokens = [String]()
    var cellHeights: [IndexPath: CGFloat] = [:]
    var allMessages = [[TextMessage]]()
    var images = [PHAsset]()

    @IBOutlet weak var bottomBarInnerView: UIView!
    
    @IBOutlet weak var textView: UITextView!
    
    @IBOutlet weak var bottomBar: UIView!
    
    @IBOutlet weak var bottomBarHeight: NSLayoutConstraint!
    @IBOutlet var tableView: UITableView!

    @IBOutlet weak var sendTextBtn: UIButton!
    var loadingHeaderView: LoadingHeaderView?
    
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
    
    override func viewDidLoad() {
        super.viewDidLoad()
 
        tableView.delegate = self
        tableView.dataSource = self
        textView.delegate = self
        tableView.allowsSelection = true
        self.tableView.register(UINib(nibName: "TextMessageCell", bundle: nil), forCellReuseIdentifier: "textmsg")
        self.tableView.register(UINib(nibName: "PicMessageCell", bundle: nil), forCellReuseIdentifier: "picmsg")
        
        self.tableView.register(UINib(nibName: "UserPicMessageCell", bundle: nil), forCellReuseIdentifier: "userpicmsg")
        
        self.tableView.register(UINib(nibName: "UserTextMessageCell", bundle: nil), forCellReuseIdentifier: "usertextmsg")
        
        self.loadingHeaderView = LoadingHeaderView.init(frame: CGRect(x: 0, y: 0, width: self.view.frame.width, height: 50))
        self.tableView.alpha = 0.0
        
        tableView.transform = CGAffineTransform(scaleX: 1, y: -1)

        NotificationCenter.default.addObserver(self, selector: #selector(appAppeared(_:)), name: UIApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(appDisappeared(_:)), name: UIApplication.didEnterBackgroundNotification, object: nil)
        
        self.setKeyBoardNotifs()

        self.initialWidth = textView.frame.width
        self.initialHeight = textView.frame.height
        self.textViewDidChange(self.textView)
        self.setPlaceholder(textView: textView, textColor: .secondaryLabel)
       
        bottomBarInnerView.layer.cornerRadius = bottomBarInnerView.frame.height / 2
        bottomBarInnerView.clipsToBounds = true
        self.tableView.tableFooterView = self.loadingHeaderView
        self.loadingHeaderView?.cp.isHidden = true

        self.navigationItem.title = chatInfo.chatCaption
        
        self.isLoadingTexts = true

        self.load(fromInterval: ""){ query in
            self.loadMessages(fromInterval: "", query: query){ hasMore in
                self.isLoadingTexts = false
                switch hasMore{
                case true:
                    if self.allMessages.joined().count >= 15{
                        self.loadingHeaderView?.cp.isHidden = false
                    }
                    else{
                        fallthrough
                    }
                default:
                    self.loadingHeaderView?.cp.isHidden = true
                }
 
            }
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {

    }
    
    
    
    var isLoadingTexts = false
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        bottomBarInnerView.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
        bottomBarInnerView.layer.borderWidth = 1.5
        //self.textView.becomeFirstResponder()
        
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        bottomBarInnerView.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
    }
    
    
    override func viewDidAppear(_ animated: Bool) {

        self.textView.becomeFirstResponder()
    }
    
    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        self.scrollViewDidScroll(scrollView)
    }
    
    func scrollViewShouldScrollToTop(_ scrollView: UIScrollView) -> Bool {
        
        self.scrollToBottom(animate: true)
        
        return false
    }
    
    func scrollToBottom(animate: Bool)  {
        DispatchQueue.main.async {
            let point = CGPoint(x: 0, y: self.tableView.contentSize.height + self.tableView.contentInset.bottom - self.tableView.frame.height)
            if point.y >= 0{
                self.tableView.setContentOffset(point, animated: animate)
            }
        }
    }
        
    @objc func appAppeared(_ notification: Notification){
          
    
        if let view = cameraRollCollectionView.backgroundView{
            view.addViewSpinner(centerX: view.center.x, centerY: (cameraRollCollectionView.visibleSize.height / 2), width: 40, height: 40)
        }
        
        if let header = self.loadingHeaderView{
            header.addViewSpinner(centerX: header.center.x, centerY: header.center.y, width: 40, height: 40)
        }
    }
    
    @objc func appDisappeared(_ notification: Notification){
           

        
    }
    
    var selectedImage: UIImage?
    
    @IBOutlet weak var openPhotosBtn: UIButton!
    
    @IBOutlet weak var openCameraBtn: UIButton!
    
    
    
    
    
    @IBAction func sendText(_ sender: UIButton){
        let date = self.currentDate(asString: true, dateToUse: Date(), toFirestoreFormat: true).0
        
        var message: TextMessage!
        
        
        if !self.textView.text.isEmpty{
            guard let text = self.textView.text else{return}
                    
            self.textView.text.removeAll()
            self.textViewDidChange(self.textView)

            message = TextMessage(uid: userInfo.uid, message: text, textID: "", isPic: false, dp: userInfo.dp, fullname: userInfo.fullName, username: userInfo.username, timestamp: date ?? "", dpID: userInfo.dpID, index: nil, messageImg: nil, aspectRatio: nil, estimatedHeight: nil, date: date?.getDayOfWeek(date ?? ""))
            
        }
        else{
            
            if let img = self.selectedImage{
                self.selectedImage = nil
                if !self.cameraRollCollectionView.isHidden{
                    self.animatehideCameraRoll()
                }
                message = TextMessage(uid: userInfo.uid, message: nil, textID: "", isPic: true, dp: userInfo.dp, fullname: userInfo.fullName, username: userInfo.username, timestamp: date ?? "", dpID: userInfo.dpID, index: nil, messageImg: img, aspectRatio: img.size.height / img.size.width, estimatedHeight: nil, date: date?.getDayOfWeek(date ?? ""))
                
                
            }
        }
        
        self.insertRow(message: message){
            let newMessageRef: DocumentReference! = Firestore.firestore().collection("Users").document(self.chatInfo.uid).collection("Chats").document(self.chatInfo.chatID).collection("Messages").document()
            
            if let index = self.allMessages[0].firstIndex(where: {$0.textID == message.textID}){
                self.tableView.scrollToRow(at: IndexPath(row: index, section: 0), at: .top, animated: true)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    
                    if let cell = self.tableView.cellForRow(at: IndexPath(row: index, section: 0)){
                        
                        var data = [
                               "Timestamp" : date ?? "",
                               "UID" : userInfo.uid,
                               "Deleted" : false,
                               "Cell Height" : cell.frame.height] as [String : Any]
                        
                        switch message.isPic{
                        case true:
                            
                            
                            data["Aspect Ratio"] = message.aspectRatio
                            data["isPic"] = true
                            
                            if let c = cell as? PicMessageCell{
                                UIView.animate(withDuration: 0.8, delay: 0, options: [.autoreverse, .repeat], animations: {
                                    c.textImgView.alpha = 0.60
                                }, completion: nil)
                                self.uploadPhoto(image: message.messageImg!, picID: newMessageRef.documentID, completed: { success in
                                    if success{
                                        self.uploadText(newMessageRef: newMessageRef, data: data, cell: c)
                                    }
                                })
                            }
                        default:
                            if let text = message.message{
                                data["Message"] = text
                                data["isPic"] = false
                            }
                            
                            if let c = cell as? TextMessageCell{
                                
                                UIView.animate(withDuration: 0.8, delay: 0, options: [.autoreverse, .repeat], animations: {
                                    c.textViewBack.alpha = 0.60
                                }, completion: nil)
                                self.uploadText(newMessageRef: newMessageRef, data: data, cell: c)
                            }
                        }
                        self.allMessages[0][index].textID = newMessageRef.documentID
                        self.allMessages[0][index].estimatedHeight = cell.frame.height
                    }
                }
            }
        }
    }
    
    func uploadText(newMessageRef: DocumentReference, data: [String : Any], cell: UITableViewCell){
        newMessageRef.setData(data, completion: { error in
            if error != nil{
                print(error?.localizedDescription ?? "")
            }
            else{
                if let textImgView = (cell as? PicMessageCell)?.textImgView{
                    textImgView.layer.removeAllAnimations()
                    textImgView.alpha = 1.0
                }
                
                if let textMsgView = (cell as? TextMessageCell)?.textViewBack{
                    textMsgView.layer.removeAllAnimations()
                    textMsgView.alpha = 1.0
                }
            }
        })
        
    }
    
    func insertRow(message: TextMessage, completed: @escaping DownloadComplete){
        
        switch self.allMessages.indices.contains(0){
            
        case true:
            if self.allMessages[0].first?.date != message.date{
                fallthrough
            }
            else{
                self.allMessages[0].insert(message, at: 0)
                self.tableView.performBatchUpdates({
                    self.tableView.insertRows(at: [IndexPath(row: 0, section: 0)], with: .top)
                }, completion: { finished in
                    if finished{
                        completed()
                    }
                })
            }
        case false:
            self.allMessages.insert([message], at: 0)
            self.tableView.performBatchUpdates({
                self.tableView.insertSections(IndexSet(integer: 0), with: .top)
            }, completion: { finished in
                if finished{
                    completed()
                }
            })
        }
    }

        
    @objc func keyboardWillShow(_ notification: Notification) {

        let bottomPadding = self.view.safeAreaInsets.bottom

        if textView.isFirstResponder{
            if let keyboardFrame: NSValue = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue {
                if (notification.userInfo?[UIResponder.keyboardIsLocalUserInfoKey] as? Bool ?? true){
                    let keyboardRectangle = keyboardFrame.cgRectValue
                    let keyboardHeight = keyboardRectangle.height
                    self.keyBoardHeight = keyboardHeight
                    UIView.animate(withDuration: 0.2, animations: {
                        self.bottomBar.transform = CGAffineTransform(translationX: 0, y: -(keyboardHeight - bottomPadding))
                        
                        if self.tableView.contentInset.top == 0{
                            self.tableView.contentOffset.y -= keyboardHeight - bottomPadding
                        }
                        self.tableView.contentInset.top = keyboardHeight - bottomPadding
                        self.tableView.verticalScrollIndicatorInsets.top = keyboardHeight - bottomPadding
                        
                    }, completion: { finished in
                        if finished{}
                    })
                }
            }
        }
    }
    
    lazy var cameraRollCollectionView: UICollectionView = {
        
        let collectionView = UICollectionView.init(frame: CGRect(x: 0, y: self.view.frame.height - self.keyBoardHeight, width: self.view.frame.width, height: self.keyBoardHeight), collectionViewLayout: CollectionViewLayout())
        
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(UINib(nibName: "PhotosCell", bundle: nil), forCellWithReuseIdentifier: "PhotosCell")
        collectionView.isScrollEnabled = true
        collectionView.alwaysBounceVertical = true
        collectionView.backgroundColor = .systemBackground
        

        let view = UIView.init(frame: collectionView.frame)
        collectionView.backgroundView = view
        
     
        view.addViewSpinner(centerX: view.center.x, centerY: (collectionView.visibleSize.height / 2), width: 40, height: 40)
        
        self.view.addSubview(collectionView)
        
        collectionView.isHidden = true
        
        return collectionView
    }()
    
    
    
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return 1
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return self.images.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "PhotosCell", for: indexPath) as? PhotosCell
        cell?.photoImageView.clipsToBounds = true
        cell?.photoImageView.image = nil
        
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.version = .current
        
        if let layout = collectionView.collectionViewLayout as? CollectionViewLayout{
            self.downloadImage(options: options, targetSize: CGSize(width: layout.itemSize.width * 2, height: layout.itemSize.height * 2), asset: self.images[indexPath.item], completed: { image in
                DispatchQueue.main.async {
                    cell?.photoImageView.image = image
                }
            })
        }
        
        return cell!
    }
    
    func downloadImage(options: PHImageRequestOptions?, targetSize: CGSize, asset: PHAsset, completed: @escaping (UIImage?) -> ()){
        
        let manager = PHImageManager.default()
        
        manager.requestImage(for: asset,
                         
        targetSize: targetSize,
        contentMode: .aspectFill,
        
        options: options) { (result, _) in
            completed(result)
        }
    }
    
    func checkPhotosAccess(completed: @escaping (PHAuthorizationStatus, Bool) -> ()) {
        switch PHPhotoLibrary.authorizationStatus() {
        case .denied:
            
            print("Denied, request permission from settings")
            UserDefaults.standard.set(false, forKey: "AuthPhoto")
            completed(.denied, false)
        case .restricted:
            print("Restricted, device owner must approve")
            UserDefaults.standard.set(false, forKey: "AuthPhoto")
            completed(.restricted, false)
            
        case .authorized:
            
            print("Authorized, proceed")
            UserDefaults.standard.set(true, forKey: "AuthPhoto")
            completed(.authorized, false)
            
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization({ status in
                if status == .authorized  {
                    print("Permission granted, proceed")
                    UserDefaults.standard.set(true, forKey: "AuthPhoto")
                    if UserDefaults.standard.synchronize(){
                        completed(.authorized, true)
                    }
                    
                } else {
                    print("Permission denied")
                    UserDefaults.standard.set(false, forKey: "AuthPhoto")
                    completed(.denied, true)
                }
            })
        @unknown default:
            return
        }
    }
    
    internal func collectionView(_ collectionView: UICollectionView, didDeselectItemAt indexPath: IndexPath) {
        if let cell = collectionView.cellForItem(at: indexPath) as? PhotosCell{
            cell.photoImageView.alpha = 1.0
        }
    }
    
    internal func collectionView(_ collectionView: UICollectionView, shouldSelectItemAt indexPath: IndexPath) -> Bool {
        
        if collectionView.indexPathsForSelectedItems?.contains(indexPath) ?? false{
            collectionView.deselectItem(at: indexPath, animated: true)
            self.collectionView(collectionView, didDeselectItemAt: indexPath)
            self.sendPicBtn?.isHidden = true
            self.selectedImage = nil

            return false
        }
        else{
            
            return true
        }
    }
    
    internal func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        
        let asset = self.images[indexPath.item]
        
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isSynchronous = true
        options.resizeMode = .exact
        options.version = .current

        
        DispatchQueue.global(qos: .background).sync {
            self.downloadImage(options: options, targetSize: CGSize(width: asset.pixelWidth, height: asset.pixelHeight), asset: asset, completed: { image in
                
                DispatchQueue.main.async {
                    if let selectedIndexes = collectionView.indexPathsForSelectedItems?.filter({$0 != indexPath}){
                        for index in selectedIndexes{
                            collectionView.deselectItem(at: index, animated: true)
                        }
                    }
                    if let img = image{
                        self.selectedImage = img
                        self.sendPicBtn?.isHidden = false
                    }
                    else{
                        return
                    }
                }
            })
        }
    }
    
    fileprivate lazy var sendPicBtn: UIButton? = {
        
        let button = UIButton.init(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
        button.backgroundColor = .white
        button.layer.cornerRadius = button.frame.height / 2
        button.clipsToBounds = true
        button.setImage(UIImage(named: "SendIcon"), for: .normal)
        button.center.x = self.cameraRollCollectionView.center.x
        button.center.y = self.view.frame.height - 60
        button.tintColor = .cyan
        button.addTarget(self, action: #selector(self.sendText(_:)), for: .touchUpInside)
        button.setRadiusWithShadow()
        self.view.addSubview(button)
        return button
    }()
    
    fileprivate func uploadPhoto(image: UIImage, picID: String, completed: @escaping (Bool) -> ()){
        
        
        let ref = Storage.storage().reference().child(self.chatInfo.uid + "/" + "CHAT-" + self.chatInfo.chatID + "/" + "Messages" + "/" + "TEXT-" + picID + ".jpg")
        
        if let uploadData = image.jpegData(compressionQuality: 0.6){
            ref.putData(uploadData, metadata: nil, completion:{ (metaData, error) in
                if error != nil{
                    print(error?.localizedDescription ?? "no error")
                    completed(false)
                    return
                }else{
                    completed(true)
                    return
                }
            })
        }
    }
    
    fileprivate var keyBoardHeight: CGFloat = 0
    
    
    
    @IBAction func openCamera(_ sender: UIButton) {
        
    NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillShowNotification, object: nil)
    NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillHideNotification, object: nil)
        
        UIView.setAnimationsEnabled(false)
        self.textView.resignFirstResponder()
        UIView.setAnimationsEnabled(true)
        
        self.cameraView.isHidden = false
        self.cameraView.frame.origin.y = self.bottomBar.frame.maxY
        
        self.cameraView.cameraMenuBarView.isHidden = false
        self.cameraView.cameraMenuBarView.alpha = 0.0

        UIView.animate(withDuration: 0.2, animations: {
            self.cameraView.cameraMenuBarView.alpha = 1.0
        }, completion: { finished in
            self.navigationController?.setNavigationBarHidden(true, animated: true)

            if finished{
                UIView.animate(withDuration: 0.2, animations: {
                    self.bottomBar.transform = self.bottomBar.transform.translatedBy(x: 0, y: -(self.view.frame.height - self.view.safeAreaInsets.bottom - self.view.safeAreaInsets.top - self.bottomBar.frame.height + self.bottomBar.transform.ty))
                    self.cameraView.frame.origin.y = 0
                    
                }, completion: { finished in
                    if finished{

                        self.tableView.contentInset.top = 0

                        if let button = self.cameraView.cameraMenuBarView.subviews.first as? UIButton{
                            UIView.animate(withDuration: 0.5, animations: {
                                button.transform = CGAffineTransform(scaleX: 1, y: -1)
                            })
                        }
                        self.checkCameraAccess(completed: { status, firstTime in
                            if status == .authorized{
                                self.setUpCam()
                            }
                            else{
                                if firstTime{
                                    //self.hideCameraRollAndSwitchToKeyboard()
                                }
                                else{
                                    if status == .restricted{
                                        //self.hideCameraRollAndSwitchToKeyboard()
                                    }
                                    else{
                                        self.presentCameraSettings()
                                    }
                                }
                            }
                        })
                    }
                })
            }
        })
    }
    
    func presentCameraSettings() {
        let alertController = UIAlertController(title: "Sorry!",
                                                message: "Camera Access must be enabled from settings in order to use this feature",
                                                preferredStyle: .alert)
        alertController.addAction(UIAlertAction(title: "Cancel", style: .default))
        alertController.addAction(UIAlertAction(title: "Settings", style: .cancel) { _ in
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url, options: self.convertToUIApplicationOpenExternalURLOptionsKeyDictionary([:]), completionHandler: { _ in
                    // Handle
                })
            }
        })
        present(alertController, animated: true)
    }
    
    @objc func takePicture(_ sender: UIButton){
        
        let settings = AVCapturePhotoSettings()
        settings.flashMode = self.flashMode
        self.output?.capturePhoto(with: settings, delegate: self)
    }
    
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        
        if let data = photo.fileDataRepresentation(){
            if let image = UIImage(data: data){
                self.add(image: image)
            }
        }
    }
    
    func add(image: UIImage){
        
        captureSession?.removeInput((captureSession?.inputs.first)!)
        videoPreviewLayer?.removeFromSuperlayer()
        captureSession?.stopRunning()
        
        switch camPos{
        case "Front":
            let image = UIImage(cgImage: image.cgImage!, scale: image.scale, orientation: .leftMirrored)
            self.selectedImage = image
            cameraView.capture(image: image)
        default:
            self.selectedImage = image
            cameraView.capture(image: image)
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
        
        //hideBtn(sender, shown: true)
        guard let image = cameraView.displayImage.image else{return}

       // let activity = UIActivityIndicatorView()
       // activity.style = UIActivityIndicatorView.Style.whiteLarge
       // activity.translatesAutoresizingMaskIntoConstraints = false
        //displayImage.addSubview(activity)
        //activity.centerXAnchor.constraint(equalTo: sender.centerXAnchor).isActive = true
        //activity.centerYAnchor.constraint(equalTo: sender.centerYAnchor).isActive = true
        //sender.isEnabled = false
        //activity.setRadiusWithShadow()
        //activity.startAnimating()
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
        self.cameraView.resetDisplayImage()
        self.setUpCam()
    }
    
    func rotateCameraViews() throws {
        
        guard let currentCameraPosition = currentCameraPosition, let captureSession = self.captureSession, captureSession.isRunning else {
            throw CameraControllerError.captureSessionIsMissing }
        captureSession.beginConfiguration()
        func rotateCameraToFront() throws {
            self.frontCameraInput = try AVCaptureDeviceInput(device: frontCamera!)
            captureSession.removeInput(rearCameraInput!)
            if captureSession.canAddInput(self.frontCameraInput!) {
                captureSession.addInput(self.frontCameraInput!)
                self.currentCameraPosition = .front
            }
            else { throw CameraControllerError.invalidOperation }
        }
        
        func rotateCameraToRear() throws {
            self.rearCameraInput = try AVCaptureDeviceInput(device: rearCamera!)
            captureSession.removeInput(frontCameraInput!)
            if captureSession.canAddInput(self.rearCameraInput!) {
                captureSession.addInput(self.rearCameraInput!)
                self.currentCameraPosition = .rear
            }
            else { throw CameraControllerError.invalidOperation }
        }
        switch currentCameraPosition {
        case .front:
            camPos = "Back"
            try rotateCameraToRear()
        case .rear:
            camPos = "Front"
            try rotateCameraToFront()
        }
        captureSession.commitConfiguration()
    }
    
    @objc func changeFlash(_ sender: UIButton){
        guard let camPos = currentCameraPosition else{return}
        switch camPos{
        case .front:
            switch frontCamera?.hasFlash{
            case true:
                if flashMode == .on {
                    flashMode = .off
                    sender.setImage(UIImage(systemName: "bolt.slash.fill"), for: .normal)
                }
                else if flashMode == .off{
                    flashMode = .on
                    sender.setImage(UIImage(systemName: "bolt.fill"), for: .normal)
                }
            default:
                return
            }
        case .rear:
            if flashMode == .on {
                flashMode = .off
                sender.setImage(UIImage(systemName: "bolt.slash.fill"), for: .normal)
            }
            else if flashMode == .off{
                flashMode = .on
                sender.setImage(UIImage(systemName: "bolt.fill"), for: .normal)
            }
        }
    }
    
    @objc func useImage(_ sender: UIButton){
        
        self.hideCameraAnimate(){
            self.cameraView.resetDisplayImage()
            self.sendText(sender)
        }
        
    }
    
    func hideCameraAnimate(completed: @escaping DownloadComplete){
        self.navigationController?.setNavigationBarHidden(false, animated: true)

        UIView.animate(withDuration: 0.2, animations: {
            self.bottomBar.transform = .identity
            self.cameraView.frame.origin.y = self.view.frame.height
        }, completion: { finished in
            if finished{
                DispatchQueue.global(qos: .background).sync {
                    self.captureSession?.stopRunning()
                }
                self.cameraView.isHidden = true
                self.cameraView.cameraMenuBarView.isHidden = true
                self.cameraView.cameraMenuBarView.alpha = 0.0
                self.bottomBar.isHidden = false
                self.bottomBar.alpha = 1.0
                if let button = self.cameraView.cameraMenuBarView.subviews.first as? UIButton{
                    button.transform = .identity
                }
                self.setKeyBoardNotifs()
                self.videoPreviewLayer?.removeFromSuperlayer()
                self.videoPreviewLayer = nil
                self.rearCameraInput = nil
                self.output = nil
                completed()
            }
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
    
    lazy var cameraView: CameraView = {
        
        let view = CameraView.init(frame: CGRect(x: 0, y: self.bottomBar.frame.maxY, width: self.view.frame.width, height: self.view.frame.height))
        self.view.addSubview(view)
        view.dismissBtn.addTarget(self, action: #selector(closeCamera(_:)), for: .touchUpInside)
        view.captureBtn.addTarget(self, action: #selector(takePicture(_:)), for: .touchUpInside)
        view.rotateBtn.addTarget(self, action: #selector(rotateCamera(_:)), for: .touchUpInside)
        view.flashBtn.addTarget(self, action: #selector(changeFlash(_:)), for: .touchUpInside)
        view.pincher.addTarget(self, action: #selector(zoomCamera(_:)))
        view.doubleTapGesture.addTarget(self, action: #selector(rotateCamera(_:)))
        view.dragGesture.addTarget(self, action: #selector(closeCamera(_:)))
        view.bottomBar.frame.size.height = view.bottomBar.frame.height + self.view.safeAreaInsets.bottom
        view.bottomBar.frame.origin.y = view.frame.height - (view.bottomBar.frame.height)
        
        
        return view
    }()
    
    func setUpCam(){
        
        DispatchQueue.main.async {
            //self.camSwitch.isEnabled = true
            //self.flashBtn.isEnabled = true
        }
        
        prepare {(error) in
            if let error = error {
                print(error)
            }
            try? self.displayPreview(on: self.cameraView)
        }
    }
    
    @objc func closeCamera(_ sender: Any){
        
        self.hideCameraAnimate {
            //sender.
        }
    }
    
    func displayPreview(on view: UIView) throws {
        guard let captureSession = self.captureSession, captureSession.isRunning else {
            
            throw CameraControllerError.captureSessionIsMissing }
        self.videoPreviewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        self.videoPreviewLayer?.videoGravity = AVLayerVideoGravity.resizeAspectFill
        self.videoPreviewLayer?.connection?.videoOrientation = .portrait
        view.layer.insertSublayer(videoPreviewLayer!, at: 0)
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
            if(camPos == "Back"){
                let rearCamera = self.rearCamera
                self.rearCameraInput = try AVCaptureDeviceInput(device: rearCamera!)
                if captureSession.canAddInput(self.rearCameraInput!) { captureSession.addInput(self.rearCameraInput!) }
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
    
    
    func checkCameraAccess(completed: @escaping (AVAuthorizationStatus, Bool) -> ()) {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .denied:
            print("Denied, request permission from settings")
            completed(.denied, false)
            //presentCameraSettings()
        case .restricted:
            print("Restricted, device owner must approve")
            UserDefaults.standard.set(false, forKey: "AuthCam")
        case .authorized:
            print("Authorized, proceed")
            completed(.authorized, false)
            //setUpCam()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { success in
                if success {
                    print("Permission granted, proceed")
                    completed(.authorized, true)
                    //self.setUpCam()
                } else {
                    print("Permission denied")
                    completed(.denied, true)
                }
            }
        @unknown default:
            return
        }
    }
    
    
    @IBAction fileprivate func showCameraRoll(_ sender: UIButton){
        
        if self.cameraRollCollectionView.isHidden{
            
            sender.tintColor = .systemTeal

            let bottomPadding = self.view.safeAreaInsets.bottom
            
            NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillShowNotification, object: nil)
            NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillHideNotification, object: nil)
                      
            UIView.setAnimationsEnabled(false)
            self.textView.resignFirstResponder()
            UIView.setAnimationsEnabled(true)
            self.tableView.isScrollEnabled = false
    
            self.bottomBar.transform = CGAffineTransform(translationX: 0, y: -(self.keyBoardHeight - bottomPadding))
            
            self.tableView.isScrollEnabled = true
            
            self.tableView.contentInset.top = self.keyBoardHeight - bottomPadding
            self.tableView.verticalScrollIndicatorInsets.top = self.keyBoardHeight - bottomPadding
            
            
            self.cameraRollCollectionView.isHidden = false
            (self.cameraRollCollectionView.backgroundView?.subviews.first as? MapSpinnerView)?.isHidden = false

            self.cameraRollCollectionView.alpha = 0.0
            
            
            UIView.animate(withDuration: 0.2, animations: {
                self.cameraRollCollectionView.alpha = 1.0
            }, completion: { finished in
                if finished{
                    
                    self.checkPhotosAccess{ status, firstTime in
                        
                        if status == .authorized{
                            (self.cameraRollCollectionView.backgroundView?.subviews.first as? MapSpinnerView)?.isHidden = true
                            self.getImages()
                        }
                        else{
                            if firstTime{
                                self.hideCameraRollAndSwitchToKeyboard()
                            }
                            else{
                                if status == .restricted{
                                    self.hideCameraRollAndSwitchToKeyboard()
                                }
                                else{
                                    self.presentCameraRollSettings()
                                }
                            }
                        }
                    }
                }
            })
        }
        else{
            self.hideCameraRollAndSwitchToKeyboard()
        }
    }
    
    fileprivate func hideCameraRollAndSwitchToKeyboard(){
        DispatchQueue.main.async {
            UIView.setAnimationsEnabled(false)
            self.textView.becomeFirstResponder()
            UIView.setAnimationsEnabled(true)
            self.hidePhotosCollectionView()
        }
    }
    
    fileprivate func getImages() {
        
        self.images.removeAll()
        
        let assets = PHAsset.fetchAssets(with: PHAssetMediaType.image, options: nil)
        assets.enumerateObjects({ (object, count, stop) in
            // self.cameraAssets.add(object)
            self.images.append(object)
        })
        
        //In order to get latest image first, we just reverse the array
        self.images.reverse()
        
        self.cameraRollCollectionView.reloadData()
    }

    func presentCameraRollSettings() {
        let alertController = UIAlertController(
            title:
            "Sorry!",
            message:
            "Photo Library Access must be enabled from settings in order to use this feature",
            preferredStyle: .alert)
        
        alertController.addAction(UIAlertAction(title: "Cancel", style: .default) { _ in
            UIView.setAnimationsEnabled(false)
            self.textView.becomeFirstResponder()
            UIView.setAnimationsEnabled(true)
            self.hidePhotosCollectionView()
        })
        alertController.addAction(UIAlertAction(title: "Settings", style: .cancel) { _ in
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url, options: self.convertToUIApplicationOpenExternalURLOptionsKeyDictionary([:]), completionHandler: { _ in
                    // Handle
                })
            }
        })
        
        DispatchQueue.main.async {
            self.present(alertController, animated: true)
        }
    }
    
    fileprivate func convertToUIApplicationOpenExternalURLOptionsKeyDictionary(_ input: [String: Any]) -> [UIApplication.OpenExternalURLOptionsKey: Any] {
        return Dictionary(uniqueKeysWithValues: input.map { key, value in (UIApplication.OpenExternalURLOptionsKey(rawValue: key), value)})
    }
    
    func textViewDidBeginEditing(_ textView: UITextView) {
        
        if !self.cameraRollCollectionView.isHidden{
            self.hidePhotosCollectionView()
        }
    }
    
    func hidePhotosCollectionView(){
        self.cameraRollCollectionView.isHidden = true
        self.openPhotosBtn.tintColor = UIColor(named: "LoadingColor")
        self.sendPicBtn?.isHidden = true
        self.images.removeAll()
        self.selectedImage = nil
        self.cameraRollCollectionView.reloadData()
        self.setKeyBoardNotifs()
    }
    
    func setKeyBoardNotifs(){
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide), name: UIResponder.keyboardWillHideNotification, object: nil)
    }
    
    @objc func keyboardWillHide(_ notification: Notification) {
        
        if (notification.userInfo?[UIResponder.keyboardIsLocalUserInfoKey] as? Bool ?? true){
            textView.scrollRangeToVisible(NSRange(location: 0, length: 0))
            UIView.animate(withDuration: 0.2, animations: {
                self.bottomBar.transform = CGAffineTransform.identity
                self.tableView.contentInset.top = 0
                self.tableView.verticalScrollIndicatorInsets.top = 0
            })
        }
    }
    
    func group(messages: [TextMessage], initial: Bool, completed: @escaping DownloadComplete){
        

        let grouped = Dictionary(grouping: messages, by: {(element) -> String in
            return (element.date ?? "")
        })

        let sorted = grouped.keys.sorted(by: >)
        
        for (ind, key) in sorted.enumerated(){
        
            let values = grouped[key]
            
            if let messageIndex = self.allMessages.firstIndex(where: {$0.contains(where: {$0.date == key})}){
                                  
                for k in values ?? []{
                    self.allMessages[messageIndex].append(k)
                    
                    if initial{
                        if ind == sorted.count - 1{
                            self.tableView.reloadData()
                            completed()
                        }
                    }
                    else{

                        self.tableView.performBatchUpdates({
                            self.tableView.insertRows(at: [IndexPath(row: self.allMessages[messageIndex].count - 1, section: messageIndex)], with: .none)
                        }, completion: { finished in
                            if finished{
                                if ind == sorted.count - 1{
                                    completed()
                                }
                            }
                        })
                    }
                }
            }
            else{
                self.allMessages.append(values ?? [])
                if initial{
                    if ind == sorted.count - 1{
                        self.tableView.reloadData()
                        completed()
                    }
                }
                else{
                    self.tableView.performBatchUpdates({
                    self.tableView.insertSections(IndexSet(integer: self.allMessages.count - 1), with: .none)
                    }, completion: { finished in
                        if finished{
                            if ind == sorted.count - 1{
                                completed()
                            }
                        }
                    })
                }
            }
        }
    }

    
    func load(fromInterval: String, completed: @escaping (Query) -> ()){
      
        if downloader == nil{
             downloader = SDWebImageDownloader.init(config: SDWebImageDownloaderConfig.default)
        }
        

        let ref = Firestore.firestore().collection("Users").document(chatInfo.uid).collection("Chats").document(chatInfo.chatID).collection("Messages")
        
        var query: Query!
        
        if fromInterval == ""{
            query = ref.whereField("Timestamp", isLessThanOrEqualTo: currentDate(asString: true, dateToUse: Date().adding(hours: 1), toFirestoreFormat: true).0 ?? "").whereField("Deleted", isEqualTo: false).order(by: "Timestamp", descending: true).limit(to: 15)
        }
        else{
            query = ref.whereField("Timestamp", isLessThan: fromInterval).whereField("Deleted", isEqualTo: false).order(by: "Timestamp", descending: true).limit(to: 15)
        }
        
        query.getDocuments(completion: { snaps, error in
            
            self.loadingHeaderView?.cp.isHidden = true

            if error != nil{
                print(error?.localizedDescription ?? "")
                return
            }
            else{
                if let docs = snaps?.documents{
                    
                    if docs.isEmpty{
                        completed(query)
                        
                        UIView.animate(withDuration: 0.2, animations: {
                            self.tableView.alpha = 1.0
                        })
                    }
                    else{
                        var messages: [TextMessage] = [TextMessage]()
                        
                        for snapInfo in docs{
                            
                            let msg = snapInfo["Message"] as? String
                            guard let uid = snapInfo["UID"] as? String else{continue}
                            guard let timestamp = snapInfo["Timestamp"] as? String else{
                                
                                continue}
                            
                            let isPic = snapInfo["isPic"] as? Bool
                            let aspectRatio = snapInfo["Aspect Ratio"] as? CGFloat
                            let estimatedHeight = snapInfo["Cell Height"] as? CGFloat
                            let date = timestamp.getDayOfWeek(timestamp)
                                
                            if let section = self.allMessages.first(where: {$0.contains(where: {$0.textID == snapInfo.documentID})}){
                                
                                if let same = section.first(where: {$0.textID == snapInfo.documentID}){
                                    same.uid = uid
                                    same.isPic = isPic ?? false
                                    same.aspectRatio = aspectRatio
                                    same.timestamp = timestamp
                                    same.message = msg
                                    same.textID = snapInfo.documentID
                                    same.estimatedHeight = estimatedHeight
                                    same.date = date
                                }
                            }
                            else{
                                
                                let message = TextMessage(uid: uid, message: msg, textID: snapInfo.documentID, isPic: isPic ?? false, dp: nil, fullname: nil, username: nil, timestamp: timestamp, dpID: nil, index: nil, messageImg: nil, aspectRatio: aspectRatio, estimatedHeight: estimatedHeight, date: date)
                                
                                messages.append(message)
                                
                            }
                        }
                        //REMAINING SECTION APPENDED
                       
                        self.group(messages: messages, initial: true){
                            completed(query)
                        }
                        if fromInterval.isEmpty{
                            UIView.animate(withDuration: 0.2, animations: {
                                self.tableView.alpha = 1.0
                            })
                        }
                    }
                }
            }
        })
    }
    
    
    func loadMessages(fromInterval: String, query: Query, completed: @escaping (Bool) -> ()){
        
        listener = query.addSnapshotListener(includeMetadataChanges: false, listener: { snapshot, error in
            
            if error != nil{
                print(error?.localizedDescription ?? "")
                completed(true)
            }
            else{
                if let snaps = snapshot?.documentChanges{
                    
                    if snaps.isEmpty{
                        completed(false)
                    }
                    else{
                        print(snapshot?.metadata.isFromCache ?? false)
                        
                        completed(true)
                        var messages: [TextMessage] = [TextMessage]()
                        
                        for snap in snaps{ // LOADED DOCUMENTS FROM \(snapDocuments)
                            if snap.type == .added{
                                let snapInfo = snap.document
                                let msg = snapInfo["Message"] as? String
                                guard let uid = snapInfo["UID"] as? String else{continue}
                                guard let timestamp = snapInfo["Timestamp"] as? String else{continue}
                                
                                let isPic = snapInfo["isPic"] as? Bool
                                let aspectRatio = snapInfo["Aspect Ratio"] as? CGFloat
                                let estimatedHeight = snapInfo["Cell Height"] as? CGFloat
                                let date = timestamp.getDayOfWeek(timestamp)
                                    
                                if let section = self.allMessages.first(where: {$0.contains(where: {$0.textID == snapInfo.documentID})}){
                                    
                                    if let same = section.first(where: {$0.textID == snapInfo.documentID}){
                                        same.uid = uid
                                        same.isPic = isPic ?? false
                                        same.aspectRatio = aspectRatio
                                        same.timestamp = timestamp
                                        same.message = msg
                                        same.textID = snapInfo.documentID
                                        same.estimatedHeight = estimatedHeight
                                        same.date = date
                                    }
                                }
                                else{
                                    let message = TextMessage(uid: uid, message: msg, textID: snapInfo.documentID, isPic: isPic ?? false, dp: nil, fullname: nil, username: nil, timestamp: timestamp, dpID: nil, index: nil, messageImg: nil, aspectRatio: aspectRatio, estimatedHeight: estimatedHeight, date: date)
                                    
                                    messages.append(message)
                                    
                                    if fromInterval.isEmpty{
                                        if self.allMessages.isEmpty{
                                            self.allMessages.insert(messages, at: 0)
                                            self.tableView.performBatchUpdates({
                                                self.tableView.insertSections(IndexSet(integer: 0), with: .none)
                                            }, completion: nil)
                                        }
                                        else{
                                            if self.allMessages[0].contains(where: {$0.date == message.date}){
                                                self.allMessages[0].insert(message, at: 0)
                                                self.checkToMoveDpDown()
                                                self.tableView.performBatchUpdates({
                                                    self.tableView.insertRows(at: [IndexPath(row: 0, section: 0)], with: .none)
                                                }, completion: nil)
                                            
                                            }
                                            else{
                                                self.allMessages.insert(messages, at: 0)
                                                self.tableView.performBatchUpdates({
                                                    self.tableView.insertSections(IndexSet(integer: 0), with: .none)
                                                }, completion: nil)
                                            }
                                        }
                                               
                                        if message.uid == userInfo.uid{
                                            self.tableView.scrollToRow(at: IndexPath(row: 0, section: 0), at: .top, animated: true)
                                        }
                                        else{
                                            if self.tableView.indexPathsForVisibleRows?.contains(IndexPath(row: 0, section: 0)) ?? false{
                                                    self.tableView.scrollToRow(at: IndexPath(row: 0, section: 0), at: .top, animated: true)
                                            }
                                        }
                                    }
                                }
                            }
                            if snap.type == .modified{
                                switch snap.document["Deleted"]{
                                case let isDeleted as Bool:
                                    if isDeleted{
                                        fallthrough
                                    }
                                default:
                                    if let section = self.allMessages.firstIndex(where: {$0.contains(where: {$0.textID == snap.document.documentID})}){
                                        
                                        if let index = self.allMessages[section].firstIndex(where: {$0.textID == snap.document.documentID}){
                                            self.allMessages[section].remove(at: index)
                                            self.tableView.performBatchUpdates({
                                                self.tableView.deleteRows(at: [IndexPath(row: index, section: section)], with: .fade)
                                            }, completion: nil)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        })
    }
    

    
    func checkToMoveDpDown(){
        if let cell = self.tableView.cellForRow(at: IndexPath(row: 0, section: 0)){
            if let imageView = (cell as? TextMessageCell)?.userImgView ?? (cell as? PicMessageCell)?.userImgView{
                cell.addUserImage(section: 0, dp: imageView, textMsg: self.allMessages[0][1], chatVC: self)
            }
        }
    }

    
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        
        
    }
    
    func scrollViewWillEndDragging(_ scrollView: UIScrollView, withVelocity velocity: CGPoint, targetContentOffset: UnsafeMutablePointer<CGPoint>) {
        
        if scrollView is UITableView{
            if(velocity.y < 0) {
                print("Hide")
                
            } else {
                print("Unhide")
                if self.textView.isFirstResponder{
                    self.textView.resignFirstResponder()
                }
                if !self.cameraRollCollectionView.isHidden{
                    self.animatehideCameraRoll()
                }
            }
        }
    }
    
    func animatehideCameraRoll(){
        UIView.animate(withDuration: 0.2, animations: {
            self.cameraRollCollectionView.transform = CGAffineTransform(translationX: 0, y: self.view.frame.height - self.cameraRollCollectionView.frame.minY)
            self.bottomBar.transform = CGAffineTransform.identity
            self.tableView.contentInset.top = 0
            self.tableView.verticalScrollIndicatorInsets.top = 0
        }, completion: { finished in
            if finished{
                self.hidePhotosCollectionView()
                self.cameraRollCollectionView.transform = .identity
            }
        })
    }
    

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        
        if tableView.contentOffset.y >= (tableView.contentSize.height - tableView.frame.size.height){
                   
            print("fromScroll")
            let last = self.allMessages.last?.last
            if let interval = last?.timestamp{
                if !self.isLoadingTexts{
                    self.isLoadingTexts = true
                    self.load(fromInterval: interval){ query in
                        self.isLoadingTexts = false
                        self.loadMessages(fromInterval: "", query: query){ hasMore in
                            if hasMore{
                                self.isLoadingTexts = false
                            }
                            else{
                                self.loadingHeaderView?.cp.isHidden = true
                                self.tableView.tableFooterView = nil
                            }
                        }
                    }
                }
            }
        }
    }
 
    
     
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        
      
    }
    
    deinit {
        self.listener?.remove()
        self.downloader?.invalidateSessionAndCancel(true)
        self.downloader = nil
        NotificationCenter.default.removeObserver(self)
    }
    // MARK: - Table view data source

    func numberOfSections(in tableView: UITableView) -> Int {
        // #warning Incomplete implementation, return the number of sections
        return self.allMessages.count
    }
    
    func dateLblView(section: Int) -> UIView{
        
        let view = UIView.init(frame: CGRect(x: 0, y: 0, width: self.view.frame.width, height: 30))
        let sView = UIView(frame: view.frame)
        let label = UIButton.init(frame: sView.frame)
        sView.bounds = view.bounds
        label.bounds = sView.bounds
        label.addTarget(self, action: #selector(self.scrollToSection(_:)), for: .touchUpInside)
        label.tag = section
        sView.addSubview(label)
        view.addSubview(sView)
        let m = self.allMessages[section].map({$0.date}).first
        print(section)
        let attributes:[NSAttributedString.Key:Any] = [
            NSAttributedString.Key.foregroundColor : UIColor.secondaryLabel,
            NSAttributedString.Key.font : UIFont(name: "NexaW01-Heavy", size: 11)!
        ]
        label.transform = CGAffineTransform(scaleX: 1, y: -1)
        let g = getDateDiff(start: (m??.getDateFromString(timezone: TimeZone.current))!, end: Date())
        var title: String!
        if g == 0{
            title = "Today"
        }
        else if g == 1{
            title = "Yesterday"
        }
        else{
            title = m ?? ""
        }
        label.setAttributedTitle(NSAttributedString(string: title, attributes: attributes), for: .normal)
        let size = label.sizeThatFits(label.frame.size)
        label.frame.size.width = size.width + 15
        label.frame.size.height = size.height - 5
        sView.frame.size = label.frame.size
        label.center = sView.center
        sView.center = view.center
        sView.layer.cornerRadius = sView.frame.height / 2
        sView.clipsToBounds = true
        sView.addBackgroundBlur(blurEffect: UIBlurEffect(style: UIBlurEffect.Style.systemUltraThinMaterial))
        return view
    }
    
    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        
        return self.dateLblView(section: section)
    }
    
    @objc func scrollToSection(_ sender: UIButton){
        
        if let sectionHeader = sender.superview?.superview{
            
            let section = sectionHeader.tag
            let messages = self.allMessages[section]
            
            self.tableView.scrollToRow(at: IndexPath(row: messages.count - 1, section: section), at: .none, animated: true)
        }
    }

    func getDateDiff(start: Date, end: Date) -> Int  {
        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents([Calendar.Component.day], from: start, to: end)
        let seconds = dateComponents.day
        return Int(seconds!)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        // #warning Incomplete implementation, return the number of rows
        return allMessages[section].count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        let textMsg = self.allMessages[indexPath.section][indexPath.row]
        
        if textMsg.isPic{
            
            let cell = tableView.setPicMessage(indexPath: indexPath, textMsg: textMsg, chatVC: self)
            return cell
        }
        else{
            let cell = tableView.setTextMessage(indexPath: indexPath, textMsg: textMsg, chatVC: self)
            return cell
        }
    }
    var placeholderLabel = UILabel()

    func setPlaceholder(textView: UITextView, textColor: UIColor?){
        
        
        placeholderLabel.text = "Say something..."
        placeholderLabel.font = UIFont.systemFont(ofSize: 15.0)
        placeholderLabel.sizeToFit()
        placeholderLabel.backgroundColor = UIColor.clear
        placeholderLabel.textColor = textColor
        
        if !textView.subviews.contains(placeholderLabel){
            textView.addSubview(placeholderLabel)
            placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
            placeholderLabel.centerYAnchor.constraint(equalTo: textView.centerYAnchor).isActive = true
            placeholderLabel.leadingAnchor.constraint(equalTo: textView.leadingAnchor,  constant: 5).isActive = true
            placeholderLabel.isHidden = !textView.text.isEmpty
        }
        
    }
    
    var initialWidth = CGFloat()
    var initialHeight = CGFloat()
    var previousHeight = CGFloat()
    
    func textViewDidChange(_ textView: UITextView) {
        
        print("changed text")
        
        placeholderLabel.isHidden = !textView.text.isEmpty
        
        if (textView.sizeThatFits(CGSize(width: self.initialWidth, height: CGFloat.greatestFiniteMagnitude)).height) < self.initialHeight + 100{
            print("reducing")
            textView.isScrollEnabled = false
            let size = textView.sizeThatFits(CGSize(width: self.initialWidth, height: CGFloat.greatestFiniteMagnitude)).height
            self.bottomBarHeight.constant = size + 50
            
            DispatchQueue.main.async {
                
                if self.bottomBarHeight.constant > self.previousHeight + 50{
                    print("greater")
                    let difference = self.bottomBarHeight.constant - (self.previousHeight - 50)
                    self.tableView.contentOffset.y -= difference
                    
                }
                    
                else if self.bottomBarHeight.constant < self.previousHeight + 50{
                    print("less")
                    let difference = (self.previousHeight + 30) - self.bottomBarHeight.constant
                    self.tableView.contentOffset.y += difference
                }
            }
            self.previousHeight = self.bottomBarHeight.constant - 50
            
        }
        else{
            print("expanding")
            let string = textView.text.replacingOccurrences(of: " ", with: "")
            if string.count > 1000{
                textView.text.removeLast(textView.text.count - 1000)
            }
            
            if !textView.isScrollEnabled{
                DispatchQueue.main.async {
                    textView.isScrollEnabled = true
                    self.bottomBarHeight.constant = 100 + 50 + self.initialHeight
                    let difference = (self.initialHeight + 100) - self.previousHeight
                    print("Difference: \(difference)")
                    self.tableView.contentOffset.y -= difference
                }
            }
        }
        if self.textView.text.isEmpty{

            if self.openPhotosBtn.isHidden{
                self.openPhotosBtn.isHidden = false
                self.sendTextBtn.isHidden = true

                self.openPhotosBtn.alpha = 0.0
                UIView.animate(withDuration: 0.25, animations: {
                    self.openPhotosBtn.alpha = 1.0
                }, completion: { finished in
                    if finished{
                    }
                })
            }

        }
        else{

            if self.sendTextBtn.isHidden{
                self.sendTextBtn.isHidden = false
                self.openPhotosBtn.isHidden = true
                self.sendTextBtn.alpha = 0.0
                UIView.animate(withDuration: 0.25, animations: {
                    self.sendTextBtn.alpha = 1.0
                }, completion: { finished in
                    if finished{
                    }
                })
            }
        }
        bottomBar.setNeedsLayout()
        bottomBar.layoutIfNeeded()
    }
    
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        //print("Estimate: \(messages[indexPath.row].estimatedHeight ?? 0)")
        //print("Actual: \(cell.frame.height)")
      
        
    }
    
    
    func tableView(_ tableView: UITableView, didEndDisplaying cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        cellHeights[indexPath] = cell.frame.size.height
    }
    
    func tableView(_ tableView: UITableView, estimatedHeightForRowAt indexPath: IndexPath) -> CGFloat {
        guard let k = self.allMessages[indexPath.section][indexPath.row].estimatedHeight
            else{
                return UITableView.automaticDimension}
        return k
    }
    
   
    
    /*
    // Override to support conditional editing of the table view.
    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        // Return false if you do not want the specified item to be editable.
        return true
    }
    */

    /*
    // Override to support editing the table view.
    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            // Delete the row from the data source
            tableView.deleteRows(at: [indexPath], with: .fade)
        } else if editingStyle == .insert {
            // Create a new instance of the appropriate class, insert it into the array, and add a new row to the table view
        }    
    }
    */

    /*
    // Override to support rearranging the table view.
    override func tableView(_ tableView: UITableView, moveRowAt fromIndexPath: IndexPath, to: IndexPath) {

    }
    */

    /*
    // Override to support conditional rearranging of the table view.
    override func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        // Return false if you do not want the item to be re-orderable.
        return true
    }
    */

    /*
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Get the new view controller using segue.destination.
        // Pass the selected object to the new view controller.
    }
    */

}

extension UIScrollView {
    func scrollsToBottom(animated: Bool) {
        let bottomOffset = CGPoint(x: contentOffset.x,
                                   y: contentSize.height - bounds.height + adjustedContentInset.top)
        setContentOffset(bottomOffset, animated: animated)
    }
}

extension UIScrollView {

    var scrolledToTop: Bool {
        let topEdge = 0 - contentInset.top
        print("CO: \(contentOffset.y)")
        print("T: \(topEdge + self.bounds.height)")
        return contentOffset.y == topEdge
    }

    var scrolledToBottom: Bool {
        let bottomEdge = contentSize.height + contentInset.top - bounds.height
        return contentOffset.y >= bottomEdge
    }

}

extension UIView{
    
    func addBackgroundBlur(blurEffect: UIBlurEffect){
        let blurEffectView = UIVisualEffectView(effect: blurEffect)
        blurEffectView.frame = self.bounds
        blurEffectView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        self.insertSubview(blurEffectView, at: 0)
    }
    
    func addViewSpinner(centerX: CGFloat, centerY: CGFloat, width: CGFloat, height: CGFloat){
        
        if let oldSpinner = self.subviews.first(where: {$0.isKind(of: MapSpinnerView.self)}){
            oldSpinner.removeFromSuperview()
        }
        
        let spinner = MapSpinnerView.init(frame: CGRect(x: 0, y: 0, width: width, height: height))

        self.addSubview(spinner)
        
        spinner.center.x = centerX
        spinner.center.y = centerY
        spinner.animate()
    }
}

class CameraView: UIView{
    
    
    var flashBtn: UIButton!
    var dismissBtn: UIButton!
    var useBtn: UIButton!
    var saveToCameraRollBtn: UIButton!
    var retakeBtn: UIButton!
    var captureBtn: UIButton!
    var rotateBtn: UIButton!
    let pincher = UIPinchGestureRecognizer()
    
    
    
    let doubleTapGesture: UITapGestureRecognizer = {
        
        let gesture = UITapGestureRecognizer()
        gesture.numberOfTapsRequired = 2
        gesture.numberOfTouchesRequired = 1
        
        return gesture
    }()
    
    let dragGesture: UIScreenEdgePanGestureRecognizer = {
        
        let gesture = UIScreenEdgePanGestureRecognizer()
        gesture.edges = .top
        gesture.minimumNumberOfTouches = 1
        gesture.maximumNumberOfTouches = 1
        
        return gesture
    }()
    
    let configuration = UIImage.SymbolConfiguration.init(pointSize: 22, weight: UIImage.SymbolWeight.black, scale: UIImage.SymbolScale.large)

    lazy var cameraMenuBarView: UIView = {
        
        guard let statusBarBeight = UIApplication.shared.windows.first?.windowScene?.statusBarManager?.statusBarFrame.height else{return UIView()}

        let view = UIView.init(frame: CGRect(x: 0, y: statusBarBeight, width: self.frame.width, height: 60))
        view.backgroundColor = UIColor.clear
        self.dismissBtn = UIButton.init(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
        self.dismissBtn?.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        self.dismissBtn?.tintColor = UIColor.white
        self.dismissBtn?.setImage(UIImage(systemName: "chevron.up"), for: .normal)
        self.dismissBtn?.setRadiusWithShadow()
        self.dismissBtn?.center.x = view.center.x
        view.addSubview(self.dismissBtn)
        view.isHidden = true
        return view
    }()
    
    
    lazy var bottomBar: UIView = {
        
        let view = UIView.init(frame: CGRect(x: 0, y: self.frame.height - 90, width: self.frame.width, height: 120))
        view.center.x = self.center.x
        view.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        view.addSubview(self.bottomMenuBar)
        
        return view
    }()
    
    lazy var bottomMenuBar: UIView = {
        
        let view = UIView.init(frame: CGRect(x: 0, y: 10, width: self.frame.width, height: 80))
        
        //Rotate Camera Button
        self.rotateBtn = UIButton.init(frame: CGRect(x: 0, y: 10, width: 80, height: 80))
        self.rotateBtn.center.y = view.center.y
        self.rotateBtn.center.x = (view.frame.width / 3) / 2
        self.rotateBtn.tintColor = UIColor.white
        self.rotateBtn.setImage(UIImage(systemName: "camera.rotate.fill"), for: .normal)
        self.rotateBtn.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        view.addSubview(self.rotateBtn)
        
        //Capture Photo Button
        self.captureBtn = UIButton.init(frame: CGRect(x: 0, y: 10, width: 80, height: 80))
        self.captureBtn.layer.cornerRadius = self.captureBtn.frame.height / 2
        self.captureBtn.clipsToBounds = true
        self.captureBtn.center.x = view.center.x
        self.captureBtn.layer.borderWidth = 10
        self.captureBtn.layer.borderColor = UIColor(named: "LoadingColor")?.cgColor
        view.addSubview(self.captureBtn)

        //Flash Button
        self.flashBtn = UIButton.init(frame: CGRect(x: 0, y: 10, width: 80, height: 80))
        self.flashBtn.center.y = view.center.y
        self.flashBtn.center.x = view.frame.width - ((view.frame.width / 3) / 2)
        self.flashBtn.tintColor = UIColor.white
        self.flashBtn.setImage(UIImage(systemName: "bolt.slash.fill"), for: .normal)
        self.flashBtn.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        view.addSubview(self.flashBtn)
        
        
        return view
    }()
    
    lazy var displayImage: UIImageView = {
        
        let imageView = UIImageView.init(frame: self.frame)
        imageView.backgroundColor = .black
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.isUserInteractionEnabled = true
        
        guard let insets = self.superview?.safeAreaInsets else { return imageView}
        
        //Retake Button
        self.retakeBtn = UIButton.init(frame: CGRect(x: 0, y: insets.top, width: 60, height: 60))
        self.retakeBtn.tintColor = UIColor.white
        self.retakeBtn.setImage(UIImage(systemName: "xmark"), for: .normal)
        self.retakeBtn.center.x = 40
        self.retakeBtn.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        self.retakeBtn.setRadiusWithShadow()
        imageView.addSubview(self.retakeBtn)
       
        //Use Image Button
        self.useBtn = UIButton.init(frame: CGRect(x: 0, y: self.frame.height - insets.bottom - 70, width: 60, height: 60))
        self.useBtn.tintColor = .cyan
        self.useBtn.setImage(UIImage(named: "SendIcon"), for: .normal)
        self.useBtn.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        self.useBtn.backgroundColor = .white
        self.useBtn.layer.cornerRadius = self.useBtn.frame.height / 2
        self.useBtn.clipsToBounds = true
        self.useBtn.setRadiusWithShadow()
        self.useBtn.center.x = imageView.frame.width - 40
        imageView.addSubview(self.useBtn)
        
        
        
        
        //Save To Camera Roll
        self.saveToCameraRollBtn = UIButton.init(frame: CGRect(x: 0, y: self.frame.height - insets.bottom - 70, width: 60, height: 60))
        self.saveToCameraRollBtn.center.x = 40
        self.saveToCameraRollBtn.tintColor = UIColor.white
        self.saveToCameraRollBtn.setImage(UIImage(systemName: "square.and.arrow.down.fill"), for: .normal)
        self.saveToCameraRollBtn.setRadiusWithShadow()
        self.saveToCameraRollBtn.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        imageView.addSubview(self.saveToCameraRollBtn)
        
        
        
        
        self.addDisplayImageButtonTargets()

        
        
        //Safe Area Overlay View
        let view = UIView(frame: CGRect(x: 0, y: imageView.frame.maxY - insets.bottom, width: imageView.frame.width, height: insets.bottom))
        view.backgroundColor = UIColor.black.withAlphaComponent(0.75)
        imageView.addSubview(view)
        
        
        
        return imageView
    }()
    
    func addDisplayImageButtonTargets(){
        
        if let chatVC = self.superview?.getViewController() as? ChatVC{
            
            self.retakeBtn.addTarget(chatVC, action: #selector(chatVC.retakeImage(_:)), for: .touchUpInside)
            self.useBtn.addTarget(chatVC, action: #selector(chatVC.useImage(_:)), for: .touchUpInside)
            self.saveToCameraRollBtn.addTarget(chatVC, action: #selector(chatVC.saveToCameraRoll(_:)), for: .touchUpInside)
        }
    }
    
    func capture(image: UIImage?){
        self.addSubview(displayImage)
        self.displayImage.alpha = 0.0
        self.displayImage.image = image
        
        UIView.animate(withDuration: 0.2, animations: {
            self.displayImage.alpha = 1.0
        }, completion: { finished in
            self.bottomBar.isHidden = true
        })
    }
    
    
    func resetDisplayImage(){
        self.displayImage.removeFromSuperview()
        self.bottomBar.isHidden = false
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        self.backgroundColor = .black
        self.addSubview(cameraMenuBarView)
        self.addSubview(bottomBar)
        self.addGestureRecognizer(pincher)
        self.addGestureRecognizer(doubleTapGesture)
        self.addGestureRecognizer(dragGesture)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func layoutSubviews() {
        
        
    }
}

extension UIView {
    func getViewController() -> UIViewController? {
        if let nextResponder = self.next as? UIViewController {
            return nextResponder
        } else if let nextResponder = self.next as? UIView {
            return nextResponder.getViewController()
        } else {
            return nil
        }
    }
}
