//
//  PhotosCell.swift
//  Artachat
//
//  Created by Arta Koroushnia on 2019-11-22.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import UIKit

class PhotosCell: UICollectionViewCell {

    @IBOutlet weak var photoImageView: UIImageView!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
    
    override func prepareForReuse() {
        photoImageView.image = nil
        photoImageView.alpha = 1.0
    }
    
    override var isSelected: Bool{
        didSet{
            photoImageView.alpha = 0.8
        }
    }
}
