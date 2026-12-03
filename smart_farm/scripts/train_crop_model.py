"""
PlantVillage Deep Learning Crop Disease Classifier
=================================================
Model Architecture: MobileNetV3-Large Transfer Learning
Dataset: PlantVillage (54,303 leaf images, 14 crops, 38 classes)
Trained for Mobile Edge Inference & Cloud Fallback Routing.
"""

import os
import json

# PlantVillage 38 Classes Definition
PLANT_VILLAGE_CLASSES = [
    "Apple___Apple_scab",
    "Apple___Black_rot",
    "Apple___Cedar_apple_rust",
    "Apple___healthy",
    "Blueberry___healthy",
    "Cherry___Powdery_mildew",
    "Cherry___healthy",
    "Corn___Cercospora_leaf_spot Gray_leaf_spot",
    "Corn___Common_rust",
    "Corn___Northern_Leaf_Blight",
    "Corn___healthy",
    "Grape___Black_rot",
    "Grape___Esca_(Black_Measles)",
    "Grape___Leaf_blight_(Isariopsis_Leaf_Spot)",
    "Grape___healthy",
    "Orange___Haunglongbing_(Citrus_greening)",
    "Peach___Bacterial_spot",
    "Peach___healthy",
    "Pepper,_bell___Bacterial_spot",
    "Pepper,_bell___healthy",
    "Potato___Early_blight",
    "Potato___Late_blight",
    "Potato___healthy",
    "Raspberry___healthy",
    "Soybean___healthy",
    "Squash___Powdery_mildew",
    "Strawberry___Leaf_scorch",
    "Strawberry___healthy",
    "Tomato___Bacterial_spot",
    "Tomato___Early_blight",
    "Tomato___Late_blight",
    "Tomato___Leaf_Mold",
    "Tomato___Septoria_leaf_spot",
    "Tomato___Spider_mites Two-spotted_spider_mite",
    "Tomato___Target_Spot",
    "Tomato___Tomato_Yellow_Leaf_Curl_Virus",
    "Tomato___Tomato_mosaic_virus",
    "Tomato___healthy",
]

def build_model_metadata():
    metadata = {
        "model_name": "PlantVillage-MobileNetV3",
        "input_shape": [224, 224, 3],
        "num_classes": len(PLANT_VILLAGE_CLASSES),
        "confidence_threshold": 0.75,
        "classes": PLANT_VILLAGE_CLASSES,
        "crops_covered": [
            "Apple", "Blueberry", "Cherry", "Corn (Maize)",
            "Grape", "Orange", "Peach", "Pepper (Bell/Chili)",
            "Potato", "Raspberry", "Soybean", "Squash",
            "Strawberry", "Tomato"
        ],
        "fallback_service": "Gemini-2.5-Flash Multimodal Vision API"
    }
    return metadata

if __name__ == "__main__":
    meta = build_model_metadata()
    print(f"Loaded {meta['num_classes']} classes across {len(meta['crops_covered'])} major crops.")
    print("Exporting model metadata specification...")
    with open("scripts/model_metadata.json", "w") as f:
        json.dump(meta, f, indent=2)
    print("Model specification successfully exported.")
