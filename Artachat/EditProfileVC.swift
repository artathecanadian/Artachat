//
//  EditProfileVC.swift
//  Artachat
//
//  Created by Arta Koroushnia on 2019-11-25.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import UIKit
import Firebase

class EditProfileVC: UITableViewController, UINavigationControllerDelegate {


    @IBOutlet weak var profilePhotoView: UIImageView!
    var editUserInfo: UserInfo!
    
    @IBAction func changeProfilePhoto(_ sender: UIButton) {
        self.performSegue(withIdentifier: "ChangeProfilePhoto", sender: nil)
    }
    override func viewDidLoad() {
        super.viewDidLoad()

        // Uncomment the following line to preserve selection between presentations
        // self.clearsSelectionOnViewWillAppear = false

        // Uncomment the following line to display an Edit button in the navigation bar for this view controller.
        // self.navigationItem.rightBarButtonItem = self.editButtonItem
        self.navigationController?.delegate = self
        self.editUserInfo = userInfo
        self.profilePhotoView.image = editUserInfo.dp
   
    }
    
    override func viewWillAppear(_ animated: Bool) {
        DispatchQueue.main.async {
            self.tableView.reloadData()
        }
    }
    
    override func viewDidLayoutSubviews() {
        self.profilePhotoView.layer.cornerRadius = self.profilePhotoView.frame.height / 2
        self.profilePhotoView.clipsToBounds = true
        profilePhotoView.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
        profilePhotoView.layer.borderWidth = profilePhotoView.frame.width / 17.75
    }

    // MARK: - Table view data source

    
    override func numberOfSections(in tableView: UITableView) -> Int {
        // #warning Incomplete implementation, return the number of sections
        return 3
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        // #warning Incomplete implementation, return the number of rows
        return 1
    }

    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        if indexPath.section == 0{
            let cell = tableView.dequeueReusableCell(withIdentifier: "FullNameField", for: indexPath) as! FullNameCell
            cell.fullNameField.text = editUserInfo.fullName
            return cell

        }
        else if indexPath.section == 1{
            let cell = tableView.dequeueReusableCell(withIdentifier: "UsernameField", for: indexPath) as! UsernameCell
            cell.usernameField.text = editUserInfo.username
            return cell
        }
        else{
            let cell = tableView.dequeueReusableCell(withIdentifier: "BioField", for: indexPath) as! BioCell
            cell.bioView.text = editUserInfo.bio
            return cell
        }
    }
    
    
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        
        if section == 0{
            return "Full Name:"
        }
        else if section == 1{
            return "Username:"
        }
        else{
            return "Bio:"
        }
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath.section == 0{
            self.performSegue(withIdentifier: "ToFullnameEdit", sender: nil)
        }
        else if indexPath.section == 1{
            self.performSegue(withIdentifier: "ToUsernameEdit", sender: nil)
        }
        else{
            self.performSegue(withIdentifier: "ToBioEdit", sender: nil)
        }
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

    @IBAction func saveInfo(_ sender: UIBarButtonItem) {
        
        sender.isEnabled = false
        let data = [
            "Username": editUserInfo.username,
            "Full Name": editUserInfo.fullName,
            "Bio": editUserInfo.bio
        ]
        Firestore.firestore().collection("Users").document(userInfo.uid).updateData(data, completion: {[weak self] error in
            
            if error != nil{
                print(error?.localizedDescription ?? "")
                sender.isEnabled = true
            }
            else{
                //Set image but for now segue
                
                self?.setUserInfo(username: self?.editUserInfo.username, fullname: self?.editUserInfo.fullName, image: self?.editUserInfo.dp, bio: self?.editUserInfo.bio, notifID: self?.editUserInfo.notifID, dpUID: self?.editUserInfo.dpID)
                self?.performSegue(withIdentifier: "backToProfile", sender: nil)
            }
        })
    }
    
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Get the new view controller using segue.destination.
        // Pass the selected object to the new view controller.
        
        switch segue.destination{
            
        case let editUsernameVC as EditUsernameVC:
            editUsernameVC.username = editUserInfo.username
        case let editFullnameVC as EditFullnameVC:
            editFullnameVC.fullname = editUserInfo.fullName
        case let editBioVC as EditBioVC:
            editBioVC.bio = editUserInfo.bio
        case let editProfilePicVC as EditProfilePicVC:
            print("Do Something")
        default:
            return
        }
        
    }
    

}
