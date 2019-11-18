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

    init(uid: String, message: String?, textID: String, isPic: Bool, dp: UIImage?, fullname: String?, username: String?, timestamp: String, dpID: String?, index: Int?, messageImg: UIImage?, aspectRatio: CGFloat?, estimatedHeight: CGFloat?) {
        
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
        
    }
    
    convenience init(){
        self.init(uid: "", message: nil, textID: "", isPic: false, dp: nil, fullname: nil, username: nil, timestamp: "", dpID: nil, index: nil, messageImg: nil, aspectRatio: nil, estimatedHeight: nil)
    }
}

class ChatVC: UIViewController, UITableViewDelegate, UITableViewDataSource, UITextViewDelegate {

    var chatInfo = GroupChat()
    var messages = [TextMessage]()
    var listener: ListenerRegistration?
    var downloadingProfiles = [String]()
    var downloader: SDWebImageDownloader? = SDWebImageDownloader.init(config: SDWebImageDownloaderConfig.default)
    var tokens = [String]()
    var cellHeights: [IndexPath: CGFloat] = [:]

    @IBOutlet weak var textViewBack: UIView!
    @IBOutlet weak var textView: UITextView!
    
    @IBOutlet weak var bottomBar: UIView!
    
    @IBOutlet weak var bottomBarHeight: NSLayoutConstraint!
    @IBOutlet var tableView: UITableView!

    @IBOutlet weak var sendTextBtn: UIButton!
    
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
        self.tableView.alpha = 0.0
        
        NotificationCenter.default.addObserver(self, selector: #selector(appAppeared(_:)), name: UIApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(appDisappeared(_:)), name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide), name: UIResponder.keyboardWillHideNotification, object: nil)

        // Uncomment the following line to  preserve selection between presentations
        // self.clearsSelectionOnViewWillAppear = false

        // Uncomment the following line to display an Edit button in the navigation bar for this view controller.
        // self.navigationItem.rightBarButtonItem = self.editButtonItem
        
        self.initialWidth = textView.frame.width
        self.initialHeight = textView.frame.height
        self.textViewDidChange(self.textView)
        self.setPlaceholder(textView: textView, textColor: .secondaryLabel)
       
        textViewBack.layer.cornerRadius = textViewBack.frame.height / 2
        textViewBack.clipsToBounds = true
        
        self.loadMessages(fromInterval: ""){ hasMore in
            
            if hasMore{
                self.isLoading = false
            }
        }
        
        
    }
    
    var isLoading = false
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        textViewBack.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
        textViewBack.layer.borderWidth = 1
        
    }
    
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        textViewBack.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
    }
    
    
    override func viewDidAppear(_ animated: Bool) {

    }
    
    @objc func appAppeared(_ notification: Notification){
          
        NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow), name: UIResponder.keyboardWillShowNotification, object: nil)
        
        NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillHideNotification, object: nil)
          NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide), name: UIResponder.keyboardWillHideNotification, object: nil)
        
        
    }
    
    @objc func appDisappeared(_ notification: Notification){
           

        NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillHideNotification, object: nil)
        
        
    }
    
    @IBAction func sendText(_ sender: UIButton){
        sender.isEnabled = false
        let date = self.currentDate(asString: true, dateToUse: Date(), toFirestoreFormat: true).0
        
        guard let text = self.textView.text else{return}
        
        var doc: DocumentReference!
        let message = TextMessage(uid: userInfo.uid, message: text, textID: "", isPic: false, dp: userInfo.dp, fullname: userInfo.fullName, username: userInfo.username, timestamp: date ?? "", dpID: userInfo.dpID, index: self.messages.count - 1, messageImg: nil, aspectRatio: nil, estimatedHeight: nil)
    
        self.messages.append(message)
        
        self.tableView.performBatchUpdates({
            self.tableView.insertRows(at: [IndexPath(row: self.messages.count - 1, section: 0)], with: .fade)
        }, completion: { finished in
            if finished{
                self.textView.text.removeAll()
                self.textViewDidChange(self.textView)
                if let index = self.messages.firstIndex(where: {$0.textID == message.textID}){
                    self.tableView.scrollToRow(at: IndexPath(row: index, section: 0), at: .none, animated: true)

                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        if let cell = self.tableView.cellForRow(at: IndexPath(row: index, section: 0)){
                            
                            let data = [
                                "Timestamp" : date ?? "",
                                "Message" : text,
                                "UID" : userInfo.uid,
                                "isPic" : false,
                                "Cell Height" : cell.frame.height] as [String : Any]
                            
                            doc = Firestore.firestore().collection("Users").document(self.chatInfo.uid).collection("Chats").document(self.chatInfo.chatID).collection("Messages").addDocument(data: data, completion: { error in
                                
                                if error != nil{
                                    print(error?.localizedDescription ?? "")
                                }
                                else{
                                    print(doc.documentID)
                                }
                            })
                            self.messages[index].textID = doc.documentID
                            self.messages[index].estimatedHeight = cell.frame.height
                        }
                    }
                }
            }
        })
    }
        
    @objc func keyboardWillShow(_ notification: Notification) {

        let bottomPadding = self.view.safeAreaInsets.bottom
        if textView.isFirstResponder{
            if let keyboardFrame: NSValue = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue {
                let keyboardRectangle = keyboardFrame.cgRectValue
                let keyboardHeight = keyboardRectangle.height
                UIView.animate(withDuration: 0.2, animations: {
                    self.sendTextBtn.alpha = 1.0
                    self.sendTextBtn.isHidden = false
                    self.bottomBar.transform = CGAffineTransform(translationX: 0, y: -(keyboardHeight - bottomPadding))
                    self.tableView.contentOffset.y += keyboardHeight - bottomPadding
                    self.tableView.contentInset.bottom = keyboardHeight - bottomPadding
                    self.tableView.verticalScrollIndicatorInsets.bottom = keyboardHeight - bottomPadding
                })
            }
        }
    }
    
    
    
    @objc func keyboardWillHide(_ notification: Notification) {
        
        if textView.isFirstResponder{
            textView.scrollRangeToVisible(NSRange(location: 0, length: 0))
            UIView.animate(withDuration: 0.2, animations: {
                
                if self.textView.text.isEmpty{
                    self.sendTextBtn.isEnabled = false
                }
                self.bottomBar.transform = CGAffineTransform.identity
                self.tableView.contentInset.bottom = 0
                self.tableView.verticalScrollIndicatorInsets.bottom = 0
            })
        }
    }
    
    func loadMessages(fromInterval: String, completed: @escaping (Bool) -> ()){
        
        if !self.isLoading{
            self.isLoading = true
        }
        if downloader == nil{
             downloader = SDWebImageDownloader.init(config: SDWebImageDownloaderConfig.default)
        }
        
        let ref = Firestore.firestore().collection("Users").document(chatInfo.uid).collection("Chats").document(chatInfo.chatID).collection("Messages")

        var query: Query!
        
        if fromInterval == ""{
            query = ref.whereField("Timestamp", isLessThanOrEqualTo: currentDate(asString: true, dateToUse: Date().adding(hours: 1), toFirestoreFormat: true).0 ?? "").order(by: "Timestamp", descending: true).limit(to: 15)
        }
        else{
            query = ref.whereField("Timestamp", isLessThan: fromInterval).order(by: "Timestamp", descending: true).limit(to: 15)
        }
        
        listener = query.addSnapshotListener(includeMetadataChanges: false, listener: { snapshot, error in
            
            if error != nil{
                print(error?.localizedDescription ?? "")
                completed(true)
            }
            else{
                if let snaps = snapshot?.documentChanges.reversed(){
                    
                    if snaps.isEmpty{
                        completed(false)
                    }
                    else{
                        completed(true)
                        for (index, snap) in snaps.enumerated(){ // LOADED DOCUMENTS FROM \(snapDocuments)
                            
                            if snap.type == .added{
                                
                                let snapInfo = snap.document
                                let msg = snapInfo["Message"] as? String
                                guard let uid = snapInfo["UID"] as? String else{continue}
                                guard let timestamp = snapInfo["Timestamp"] as? String else{continue}
                                
                                let isPic = snapInfo["isPic"] as? Bool
                                let aspectRatio = snapInfo["Aspect"] as? CGFloat
                                let estimatedHeight = snapInfo["Cell Height"] as? CGFloat
                                    
                                if let same = self.messages.first(where: {$0.textID == snapInfo.documentID}){
                                    same.uid = uid
                                    same.isPic = isPic ?? false
                                    same.aspectRatio = aspectRatio
                                    same.timestamp = timestamp
                                    same.message = msg
                                    same.textID = snapInfo.documentID
                                    same.estimatedHeight = estimatedHeight
                                    
                                    guard let sameIndex = same.index else{continue}
                                    self.tableView.alpha = 1.0
                                    self.tableView.performBatchUpdates({
                                        self.tableView.reloadRows(at: [IndexPath(row: sameIndex, section: 0)], with: .none)
                                    }, completion: nil)
                                }
                                else{
                                    
                                    let message = TextMessage(uid: uid, message: msg, textID: snapInfo.documentID, isPic: isPic ?? false, dp: nil, fullname: nil, username: nil, timestamp: timestamp, dpID: nil, index: nil, messageImg: nil, aspectRatio: aspectRatio, estimatedHeight: estimatedHeight)
                                    self.messages.insert(message, at: index)
                                    
                                    self.messages.sort(by: {$0.timestamp < $1.timestamp})
                                    guard let realIndex = self.messages.firstIndex(where: {$0.textID == snapInfo.documentID}) else {
                                        self.messages.removeAll(where: {$0.textID == snapInfo.documentID})
                                        continue}
                                    message.index = realIndex
                                    self.tableView.performBatchUpdates({
                                        self.tableView.insertRows(at: [IndexPath(row: realIndex, section: 0)], with: .automatic)
                                    }, completion: { finished in
                                        if finished{
                                            
                                            if self.messages.count == snaps.count{
                                                if realIndex == (self.messages.count) - 1{
                                                    print(realIndex)
                                                    self.tableView.scrollToRow(at: IndexPath(row: realIndex, section: 0), at: .bottom, animated: false)
                                                    DispatchQueue.main.async {
                                                        UIView.animate(withDuration: 0.1, animations: {
                                                            self.tableView.alpha = 1.0
                                                        }, completion: { finished in
                                                            if finished{
                                                            }
                                                        })
                                                    }
                                                }
                                                print("Done!")
                                            }
                                            else{
                                                if message.uid == userInfo.uid{
                                                    guard let scrollIndex = self.messages.firstIndex(where: {$0.textID == message.textID}) else{return}
                                                    if scrollIndex == self.messages.count - 1{
                                                        self.tableView.scrollToRow(at: IndexPath(row: scrollIndex, section: 0), at: .bottom, animated: true)
                                                    }
                                                }
                                            }
                                        }
                                    })
                                }
                            }
                            else if snap.type == .removed{
                                
                                if let index = self.messages.firstIndex(where: {$0.textID == snap.document.documentID}){
                                    self.messages.remove(at: index)
                                    self.cellHeights.removeValue(forKey: IndexPath(row: index, section: 0))
                                    self.tableView.performBatchUpdates({
                                        self.tableView.deleteRows(at: [IndexPath(row: index, section: 0)], with: .none)
                                    }, completion: nil)
                                }
                            }
                        }
                    }
                }
            }
        })
    }
    
  
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        
        let actualPosition = scrollView.panGestureRecognizer.translation(in: scrollView.superview)
        if (actualPosition.y > 0){
            if tableView.scrolledToTop{
                 if let last = self.messages.first{
                    let interval = last.timestamp
                    if !self.isLoading{
                 
                        self.isLoading = true
                        DispatchQueue.main.async {
                            self.loadMessages(fromInterval: interval){ hasMore in
                                if hasMore{
                                    print("fromScroll")
                                    self.isLoading = false
                                }
                                else{
                                }
                            }
                        }
                    }
                }
            }
        }else{
        }
    }
    
    func scrollViewWillEndDragging(_ scrollView: UIScrollView, withVelocity velocity: CGPoint, targetContentOffset: UnsafeMutablePointer<CGPoint>) {
        
        if scrollView is UITableView{
            
            if(scrollView.contentSize.height > scrollView.bounds.height){
                if(velocity.y > 0) {
                    print("Hide")
                } else {
                    print("Unhide")
                    if self.textView.isFirstResponder{
                        self.textView.resignFirstResponder()
                    }
                }
            }
        }
    }
    
 
     
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        
        self.tableView.performBatchUpdates({
            self.tableView.reloadRows(at: [indexPath], with: .fade)
        }, completion: nil)
    }

    override func viewDidDisappear(_ animated: Bool) {
        self.listener?.remove()
        self.downloader?.invalidateSessionAndCancel(true)
        self.downloader = nil
        NotificationCenter.default.removeObserver(self)
    }
    // MARK: - Table view data source

    func numberOfSections(in tableView: UITableView) -> Int {
        // #warning Incomplete implementation, return the number of sections
        return 1
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        // #warning Incomplete implementation, return the number of rows
        return self.messages.count
    }

    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        let textMsg = self.messages[indexPath.row]
        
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
            self.bottomBarHeight.constant = size + 30
            
            DispatchQueue.main.async {
                
                if self.bottomBarHeight.constant > self.previousHeight + 30{
                    print("greater")
                    let difference = self.bottomBarHeight.constant - (self.previousHeight - 30)
                    self.tableView.contentOffset.y += difference
                    
                }
                    
                else if self.bottomBarHeight.constant < self.previousHeight + 30{
                    print("less")
                    let difference = (self.previousHeight + 30) - self.bottomBarHeight.constant
                    self.tableView.contentOffset.y -= difference
                }
            }
            self.previousHeight = self.bottomBarHeight.constant - 30
            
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
                    self.bottomBarHeight.constant = 100 + 30 + self.initialHeight
                    let difference = (self.initialHeight + 100) - self.previousHeight
                    print("Difference: \(difference)")
                    self.tableView.contentOffset.y += difference
                }
            }
        }
        if self.textView.text.isEmpty{
            self.sendTextBtn.isEnabled = false
        }
        else{
            self.sendTextBtn.isEnabled = true
        }
        bottomBar.setNeedsLayout()
        bottomBar.layoutIfNeeded()
    }
    
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        print("Estimate: \(messages[indexPath.row].estimatedHeight ?? 0)")
        print("Actual: \(cell.frame.height)")
        cellHeights[indexPath] = cell.frame.size.height
        
    }
    
    func tableView(_ tableView: UITableView, didEndDisplaying cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        cellHeights[indexPath] = cell.frame.size.height
    }
    
    func tableView(_ tableView: UITableView, estimatedHeightForRowAt indexPath: IndexPath) -> CGFloat {
        guard let k = self.messages[indexPath.row].estimatedHeight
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
        y: contentSize.height - bounds.height + adjustedContentInset.bottom)
        setContentOffset(bottomOffset, animated: animated)
    }
}

extension UIScrollView {

    var scrolledToTop: Bool {
        let topEdge = 0 - contentInset.top
        print("CO: \(contentOffset.y)")
        print("T: \(topEdge + self.bounds.height)")
        return contentOffset.y <= topEdge + self.bounds.height / 2
    }

    var scrolledToBottom: Bool {
        let bottomEdge = contentSize.height + contentInset.bottom - bounds.height
        return contentOffset.y >= bottomEdge
    }

}
