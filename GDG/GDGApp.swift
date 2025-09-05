import SwiftUI
import PhotosUI

// MARK: - Model
struct Flashcard: Identifiable {
    let id = UUID()
    var question: String
    var answer: String
    var image: UIImage?
    var learned: Bool = false
}

// MARK: - Main App
@main
struct FlashcardsApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

// MARK: - Content View
struct ContentView: View {
    @State private var flashcards: [Flashcard] = []
    @State private var currentIndex = 0
    @State private var showAnswer = false
    @State private var showAddCard = false

    var body: some View {
        VStack {
            if !flashcards.isEmpty {
                Text("Card \(currentIndex + 1) of \(flashcards.count)")
                    .font(.headline)
                    .padding()

                ZStack {
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color.blue.opacity(0.2))
                        .frame(height: 300)
                        .onTapGesture { showAnswer.toggle() }

                    VStack {
                        if let img = flashcards[currentIndex].image {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .frame(height: 150)
                        }
                        Text(showAnswer ? flashcards[currentIndex].answer : flashcards[currentIndex].question)
                            .font(.title2)
                            .padding()
                    }
                }
                .padding()

                HStack {
                    Button("Prev") {
                        goToPreviousCard()
                    }
                    .disabled(flashcards.filter { !$0.learned }.count <= 1)

                    Button("Mark Learned") {
                        flashcards[currentIndex].learned = true
                        goToNextCard()
                    }

                    Button("Next") {
                        goToNextCard()
                    }
                    .disabled(flashcards.filter { !$0.learned }.count <= 1)
                }
                .padding()
            } else {
                Text("No flashcards yet. Add one!")
                    .padding()
            }

            Button("Add Card") {
                showAddCard = true
            }
            .padding()
            .sheet(isPresented: $showAddCard) {
                AddCardView { newCard in
                    flashcards.append(newCard)
                    if flashcards.count == 1 { currentIndex = 0 }
                }
            }
        }
        .padding()
    }

    // MARK: - Navigation Logic
    func goToNextCard() {
        let unlearned = flashcards.enumerated().filter { !$0.element.learned }
        guard let currentPos = unlearned.firstIndex(where: { $0.offset == currentIndex }) else { return }
        let nextPos = (currentPos + 1) % unlearned.count
        currentIndex = unlearned[nextPos].offset
        showAnswer = false
    }

    func goToPreviousCard() {
        let unlearned = flashcards.enumerated().filter { !$0.element.learned }
        guard let currentPos = unlearned.firstIndex(where: { $0.offset == currentIndex }) else { return }
        let prevPos = (currentPos - 1 + unlearned.count) % unlearned.count
        currentIndex = unlearned[prevPos].offset
        showAnswer = false
    }
}

// MARK: - Add Card View
struct AddCardView: View {
    @Environment(\.dismiss) var dismiss
    @State private var question = ""
    @State private var answer = ""
    @State private var selectedImage: UIImage? = nil
    @State private var showImagePicker = false

    var onSave: (Flashcard) -> Void

    var body: some View {
        NavigationView {
            Form {
                TextField("Question", text: $question)
                TextField("Answer", text: $answer)

                if let img = selectedImage {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 150)
                }

                Button("Select Image") {
                    showImagePicker = true
                }
            }
            .navigationTitle("New Flashcard")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let card = Flashcard(question: question, answer: answer, image: selectedImage)
                        onSave(card)
                        dismiss()
                    }
                    .disabled(question.isEmpty || answer.isEmpty)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(image: $selectedImage)
            }
        }
    }
}

// MARK: - Image Picker
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else { return }
            provider.loadObject(ofClass: UIImage.self) { image, _ in
                DispatchQueue.main.async {
                    self.parent.image = image as? UIImage
                }
            }
        }
    }
}
