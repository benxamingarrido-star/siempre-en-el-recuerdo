import SwiftUI
import UIKit
import Vision
import ImageIO
import PhotosUI
import UniformTypeIdentifiers
import UserNotifications

struct Recuerdo: Identifiable, Codable {
    var id = UUID()
    var name: String
    var date: Date
    var relation = ""
    var notes = ""
    var photo: Data?
    var reminder = false
    var hour: Int? = nil
    var minute: Int? = nil
    var cardText: String? = nil
    var nextAnniversary: Date {
        let calendar = Calendar.current
        let parts = calendar.dateComponents([.month, .day], from: date)
        return calendar.nextDate(after: calendar.startOfDay(for: Date()).addingTimeInterval(-1), matching: parts, matchingPolicy: .strict) ?? date
    }
}
struct Backup: Codable { var version = 1; var records: [Recuerdo] }
struct JSONFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
@MainActor final class Archive: ObservableObject {
    @Published var records: [Recuerdo] = []
    @Published var message = ""
    @Published var cloudStatus = "Comprobando iCloud…"
    private var loadFailed = false
    private let url = URL.documentsDirectory.appending(path: "recuerdos.json")
    private let cloudContainerID = "iCloud.org.benxamin.siempreenelrecuerdo"
    private let cloudFileName = "mis-recuerdos-icloud.json"
    init() {
        if FileManager.default.fileExists(atPath: url.path) {
            do { records = try JSONDecoder().decode([Recuerdo].self, from: Data(contentsOf: url)) }
            catch { loadFailed = true; message = "No se pudo abrir el archivo. No añadas cambios antes de recuperar una copia." }
        }
    }
    func commit(_ updated: [Recuerdo], recovering: Bool = false) throws {
        guard !loadFailed || recovering else { throw CocoaError(.fileReadCorruptFile) }
        let bytes = try JSONEncoder().encode(updated)
        if loadFailed && recovering { try FileManager.default.copyItem(at: url, to: url.deletingLastPathComponent().appendingPathComponent("recuerdos-danados-\(UUID()).json")) }
        try bytes.write(to: url, options: [.atomic, .completeFileProtection])
        records = updated
        loadFailed = false
    }
    func save(_ record: Recuerdo) async throws {
        try commit(records.filter { $0.id != record.id } + [record])
        await schedule(record)
        await backupToCloud()
    }
    func delete(_ record: Recuerdo) throws {
        try commit(records.filter { $0.id != record.id })
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [record.id.uuidString])
        Task { await backupToCloud() }
    }
    private func cloudBackupURL() async -> URL? {
        let containerID = cloudContainerID
        let fileName = cloudFileName
        return await Task.detached(priority: .utility) {
            guard FileManager.default.ubiquityIdentityToken != nil,
                  let container = FileManager.default.url(forUbiquityContainerIdentifier: containerID) else { return nil }
            return container.appending(path: "Documents").appending(path: fileName)
        }.value
    }
    func checkCloud() async {
        if await cloudBackupURL() != nil {
            cloudStatus = "iCloud está disponible. La copia se guarda automáticamente al cambiar un recuerdo."
        } else {
            cloudStatus = "iCloud no está disponible en este iPhone. Inicia sesión en iCloud y activa iCloud Drive para guardar la copia allí; mientras tanto, tus recuerdos siguen guardados en el iPhone."
        }
    }
    func backupToCloud(manual: Bool = false) async {
        guard !records.isEmpty else {
            if manual { message = "Todavía no hay recuerdos para guardar en iCloud." }
            return
        }
        guard let destination = await cloudBackupURL() else {
            cloudStatus = "iCloud no está disponible en este iPhone. Tus recuerdos siguen guardados en el iPhone."
            if manual { message = cloudStatus }
            return
        }
        do {
            let bytes = try JSONEncoder().encode(Backup(records: records))
            try await Task.detached(priority: .utility) {
                try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
                var coordinationError: NSError?
                var writeError: Error?
                NSFileCoordinator().coordinate(writingItemAt: destination, options: .forReplacing, error: &coordinationError) { coordinatedURL in
                    do { try bytes.write(to: coordinatedURL, options: [.atomic]) } catch { writeError = error }
                }
                if let coordinationError { throw coordinationError }
                if let writeError { throw writeError }
            }.value
            cloudStatus = "Copia guardada en iCloud el \(Date().formatted(date: .abbreviated, time: .shortened))."
            if manual { message = "Copia guardada en iCloud." }
        } catch {
            cloudStatus = "No se pudo guardar la copia en iCloud. Tus recuerdos siguen guardados en el iPhone."
            if manual { message = cloudStatus }
        }
    }
    func cloudBackupData() async throws -> Data {
        guard let source = await cloudBackupURL() else {
            throw NSError(domain: "SiempreEnElRecuerdo", code: 1, userInfo: [NSLocalizedDescriptionKey: "iCloud no está disponible en este iPhone."])
        }
        return try await Task.detached(priority: .utility) {
            guard FileManager.default.fileExists(atPath: source.path) else {
                throw NSError(domain: "SiempreEnElRecuerdo", code: 2, userInfo: [NSLocalizedDescriptionKey: "Todavía no hay una copia guardada en iCloud."])
            }
            if FileManager.default.isUbiquitousItem(at: source) {
                let values = try source.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey])
                if values.ubiquitousItemDownloadingStatus != .current {
                    try FileManager.default.startDownloadingUbiquitousItem(at: source)
                    throw NSError(domain: "SiempreEnElRecuerdo", code: 3, userInfo: [NSLocalizedDescriptionKey: "La copia de iCloud se está descargando. Espera unos segundos y vuelve a intentarlo."])
                }
            }
            var coordinationError: NSError?
            var readError: Error?
            var data = Data()
            NSFileCoordinator().coordinate(readingItemAt: source, options: [], error: &coordinationError) { coordinatedURL in
                do { data = try Data(contentsOf: coordinatedURL) } catch { readError = error }
            }
            if let coordinationError { throw coordinationError }
            if let readError { throw readError }
            guard data.count <= 100 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
            return data
        }.value
    }
    func schedule(_ record: Recuerdo) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [record.id.uuidString])
        guard record.reminder else { return }
        do {
            guard try await center.requestAuthorization(options: [.alert, .sound]) else {
                message = "Recuerdo guardado. Para recibir avisos, permite las notificaciones en Ajustes."
                return
            }
            var components = Calendar.current.dateComponents([.month, .day], from: record.date)
            components.hour = record.hour ?? 9; components.minute = record.minute ?? 0
            let content = UNMutableNotificationContent()
            content.title = "Siempre en el recuerdo"
            content.body = "Hoy recordamos a \(record.name)."
            content.sound = .default
            try await center.add(UNNotificationRequest(identifier: record.id.uuidString, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true)))
            message = "Aviso anual programado para \(record.name)."
        } catch { message = "El recuerdo está guardado, pero no se pudo programar su aviso: \(error.localizedDescription)" }
    }
    func restore(_ data: Data) async throws {
        let decoded: [Recuerdo]
        if let backup = try? JSONDecoder().decode(Backup.self, from: data), backup.version == 1 {
            decoded = backup.records
        } else {
            let backup = try JSONDecoder().decode(WebBackup.self, from: data)
            guard backup.version == 1 else { throw CocoaError(.coderReadCorrupt) }
            decoded = try backup.records.map { try $0.native() }
        }
        guard Set(decoded.map(\.id)).count == decoded.count, decoded.allSatisfy({ !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else { throw CocoaError(.coderReadCorrupt) }
        let ids = Set(decoded.map(\.id))
        try commit(records.filter { !ids.contains($0.id) } + decoded, recovering: true)
        for record in decoded { await schedule(record) }
        await backupToCloud()
    }
}
struct WebBackup: Decodable { var version: Int; var records: [WebRecord] }
struct WebRecord: Decodable {
    var id: String; var name: String; var date: String; var relation: String?; var notes: String?; var photo: String?
    func native() throws -> Recuerdo {
        let formatter = DateFormatter(); formatter.locale = Locale(identifier: "en_US_POSIX"); formatter.dateFormat = "yyyy-MM-dd"; formatter.isLenient = false
        guard let day = formatter.date(from: date), let uuid = UUID(uuidString: id) else { throw CocoaError(.coderReadCorrupt) }
        var bytes: Data?
        if let photo, !photo.isEmpty {
            guard let comma = photo.firstIndex(of: ","), photo.hasPrefix("data:image/"), let result = Data(base64Encoded: String(photo[photo.index(after: comma)...])) else { throw CocoaError(.coderReadCorrupt) }
            bytes = result
        }
        return Recuerdo(id: uuid, name: name, date: day, relation: relation ?? "", notes: notes ?? "", photo: bytes)
    }
}
@main struct RecuerdoApp: App {
    @StateObject private var archive = Archive()
    var body: some Scene { WindowGroup { ContentView().environmentObject(archive) } }
}
struct ContentView: View {
    @EnvironmentObject private var archive: Archive
    @State private var search = ""
    @State private var editor: Recuerdo?
    @State private var deleting: Recuerdo?
    @State private var exporting = false
    @State private var importing = false
    @State private var pendingImport: Data?
    @State private var file = JSONFile(data: Data())
    private var filtered: [Recuerdo] { archive.records.filter { search.isEmpty || $0.name.localizedStandardContains(search) }.sorted { $0.nextAnniversary < $1.nextAnniversary } }
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Tarjetas, recuerdos y aniversarios en tu iPhone.")
                    Button("Añadir una persona", systemImage: "plus") { editor = Recuerdo(name: "", date: Date()) }
                }
                if archive.records.isEmpty { Text("Todavía no hay recuerdos. Añade una persona o restaura una copia de la versión web.") }
                ForEach(filtered) { record in
                    NavigationLink(record.name) { DetailView(record: archive.records.first(where: { $0.id == record.id }) ?? record, edit: { editor = archive.records.first(where: { $0.id == record.id }) ?? record }, remove: { deleting = record }) }
                        .accessibilityAction(named: Text("Editar")) { editor = record }
                        .accessibilityAction(named: Text("Eliminar")) { deleting = record }
                }
                NavigationLink("Ajustes y copias de seguridad") { Form {
                    Section("Copia en iCloud") {
                        Text("Al guardar o cambiar un recuerdo, la app guarda también una copia en tu iCloud, en la carpeta de Siempre en el recuerdo. Solo tú puedes acceder a tu iCloud.")
                        Text(archive.cloudStatus)
                        Button("Guardar copia en iCloud ahora") { Task { await archive.backupToCloud(manual: true) } }
                        Button("Restaurar copia de iCloud") {
                            Task {
                                do { pendingImport = try await archive.cloudBackupData() }
                                catch { archive.message = error.localizedDescription }
                            }
                        }
                    }
                    Section("Copias de seguridad") {
                    Text("Los recuerdos se guardan en este iPhone y, si iCloud está disponible, también se guarda una copia en tu iCloud. No hay sincronización propia con la web.")
                    Button("Exportar copia") {
                        do { file = JSONFile(data: try JSONEncoder().encode(Backup(records: archive.records))); exporting = true }
                        catch { archive.message = error.localizedDescription }
                    }
                    Button("Restaurar copia nativa o de la web") { importing = true }
                } }.navigationTitle("Ajustes")
                .confirmationDialog("¿Restaurar la copia? Los recuerdos con el mismo identificador se actualizarán; los demás se conservarán.", isPresented: Binding(get: { pendingImport != nil }, set: { if !$0 { pendingImport = nil } }), titleVisibility: .visible) {
                    Button("Restaurar") {
                        if let bytes = pendingImport { Task { do { try await archive.restore(bytes); if archive.message.isEmpty { archive.message = "Copia restaurada." } } catch { archive.message = "Copia no válida o almacenamiento no disponible." } } }; pendingImport = nil
                    }
                } }
            }
            .navigationTitle("Siempre en el recuerdo")
            .task { await archive.checkCloud(); await archive.backupToCloud() }
            .searchable(text: $search, prompt: "Buscar una persona")
            .sheet(item: $editor) { record in EditorView(record: record).environmentObject(archive) }
            .confirmationDialog("¿Eliminar el recuerdo de \(deleting?.name ?? "")?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
                Button("Eliminar", role: .destructive) {
                    if let record = deleting { do { try archive.delete(record) } catch { archive.message = error.localizedDescription } }; deleting = nil
                }
            }
            .alert("Información", isPresented: Binding(get: { !archive.message.isEmpty }, set: { if !$0 { archive.message = "" } })) { Button("Aceptar") { archive.message = "" } } message: { Text(archive.message) }
            .fileExporter(isPresented: $exporting, document: file, contentType: .json, defaultFilename: "mis-recuerdos-nativa") { result in if case .failure(let error) = result { archive.message = error.localizedDescription } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                do {
                    let url = try result.get(); let access = url.startAccessingSecurityScopedResource(); defer { if access { url.stopAccessingSecurityScopedResource() } }
                    let bytes = try Data(contentsOf: url)
                    guard bytes.count <= 100 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
                    pendingImport = bytes
                } catch { archive.message = "No se pudo leer la copia: \(error.localizedDescription)" }
            }
            .confirmationDialog("¿Restaurar la copia? Los recuerdos con el mismo identificador se actualizarán; los demás se conservarán.", isPresented: Binding(get: { pendingImport != nil }, set: { if !$0 { pendingImport = nil } }), titleVisibility: .visible) {
                Button("Restaurar") {
                    if let bytes = pendingImport { Task { do { try await archive.restore(bytes); if archive.message.isEmpty { archive.message = "Copia restaurada." } } catch { archive.message = "Copia no válida o almacenamiento no disponible." } } }; pendingImport = nil
                }
            }
        }
    }
}
struct EditorView: View {
    @EnvironmentObject var archive: Archive
    @Environment(\.dismiss) var dismiss
    @State var record: Recuerdo
    @State private var selected: PhotosPickerItem?
    @State private var camera = false
    @State private var time = Date()
    @State private var busy = false
    @State private var errorText = ""
    var body: some View {
        NavigationStack {
            Form {
                Section("Datos de la persona") {
                    TextField("Nombre y apellidos", text: $record.name)
                    DatePicker("Fecha de fallecimiento", selection: $record.date, in: ...Date(), displayedComponents: .date)
                    TextField("Relación contigo", text: $record.relation)
                }
                Section("Tarjeta y palabras de recuerdo") {
                    TextField("Texto transcrito o recuerdo personal", text: $record.notes, axis: .vertical).lineLimit(5...15)
                    TextField("Texto reconocido de la tarjeta (editable)", text: Binding(get: { record.cardText ?? "" }, set: { record.cardText = $0 }), axis: .vertical)
                    Button("Hacer fotografía") { if UIImagePickerController.isSourceTypeAvailable(.camera) { camera = true } else { errorText = "Cámara no disponible." } }
                    if record.photo != nil { Button("Reconocer texto de la fotografía") { recognize() }.disabled(busy) }
                    PhotosPicker(selection: $selected, matching: .images) { Label("Seleccionar fotografía de la tarjeta", systemImage: "photo") }
                    if record.photo != nil { Button("Quitar fotografía", role: .destructive) { record.photo = nil; selected = nil } }
                }
                Section("Aniversario") {
                    Toggle("Avisarme cada año", isOn: $record.reminder)
                    if record.reminder { DatePicker("Hora del aviso", selection: $time, displayedComponents: .hourAndMinute) }
                    Text("El 29 de febrero se avisa únicamente en años bisiestos. Requiere permiso de notificaciones.")
                }
            }
            .navigationTitle("Guardar recuerdo")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) { Button(busy ? "Guardando" : "Guardar") {
                    record.hour = Calendar.current.component(.hour, from: time); record.minute = Calendar.current.component(.minute, from: time)
                    busy = true; record.name = record.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    Task { do { try await archive.save(record); dismiss() } catch { errorText = "No se pudo guardar: \(error.localizedDescription)"; busy = false } }
                }.disabled(busy || record.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
            }
            .onAppear { time = Calendar.current.date(bySettingHour: record.hour ?? 9, minute: record.minute ?? 0, second: 0, of: Date()) ?? Date() }
            .sheet(isPresented: $camera) { CameraView { image in record.photo = image.jpegData(compressionQuality: 0.75); camera = false } }
            .onChange(of: selected) { _, item in
                guard let item else { return }
                busy = true
                Task {
                    do {
                        guard let bytes = try await item.loadTransferable(type: Data.self), bytes.count <= 20 * 1024 * 1024, let image = UIImage(data: bytes), let jpeg = image.jpegData(compressionQuality: 0.75) else { throw CocoaError(.fileReadCorruptFile) }
                        record.photo = jpeg
                    } catch { errorText = "No se pudo cargar la fotografía. Prueba con una imagen de menos de 20 MB." }
                    busy = false
                }
            }
            .alert("No se pudo completar", isPresented: Binding(get: { !errorText.isEmpty }, set: { if !$0 { errorText = "" } })) { Button("Aceptar") { errorText = "" } } message: { Text(errorText) }
        }.interactiveDismissDisabled(busy)
    }
    private func recognize() {
        guard let data = record.photo else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                request.recognitionLanguages = ["es-ES", "en-US"]
                try VNImageRequestHandler(data: data, options: [:]).perform([request])
                let result = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
                if result.isEmpty { errorText = "No se encontró texto." } else { record.cardText = result }
            } catch { errorText = "No se pudo reconocer el texto." }
        }
    }
}
struct DetailView: View {
    var record: Recuerdo
    var edit: () -> Void
    var remove: () -> Void
    var body: some View {
        List {
            Text(record.name).accessibilityAddTraits(.isHeader)
            Text(record.relation)
            Text("Fallecimiento: \(record.date.formatted(date: .long, time: .omitted))")
            Text("Próximo aniversario: \(record.nextAnniversary.formatted(date: .long, time: .omitted))")
            if let data = record.photo, let image = UIImage(data: data) { Image(uiImage: image).resizable().scaledToFit().accessibilityLabel("Fotografía del recordatorio de \(record.name)") }
            if let text = record.cardText, !text.isEmpty { Text(text).textSelection(.enabled) }
            Text(record.notes).textSelection(.enabled)
            Text(record.reminder ? "Aviso solicitado a las \(record.hour ?? 9):\(String(format: "%02d", record.minute ?? 0))" : "Sin aviso anual")
            Button("Editar", action: edit)
            Button("Eliminar", role: .destructive, action: remove)
        }.navigationTitle(record.name)
    }
}
struct CameraView: UIViewControllerRepresentable {
    @Environment(\.dismiss) var dismiss
    var completion: (UIImage) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIViewController(context: Context) -> UIImagePickerController { let picker = UIImagePickerController(); picker.sourceType = .camera; picker.delegate = context.coordinator; return picker }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var parent: CameraView
        init(_ parent: CameraView) { self.parent = parent }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) { if let image = info[.originalImage] as? UIImage { parent.completion(image) }; parent.dismiss() }
    }
}
