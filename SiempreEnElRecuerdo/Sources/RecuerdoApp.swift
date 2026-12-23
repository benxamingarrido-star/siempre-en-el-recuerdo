import SwiftUI
import UIKit
import Vision
import ImageIO
import PhotosUI
import UniformTypeIdentifiers
import UserNotifications
import AVFoundation
import AVKit

// MARK: - Idiomas (español, gallego, catalán y euskera, desde Ajustes)

enum AppLanguage: String, CaseIterable, Identifiable {
    case es, gl, ca, eu
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .es: return "Español"
        case .gl: return "Galego"
        case .ca: return "Català"
        case .eu: return "Euskara"
        }
    }
    var locale: Locale { Locale(identifier: rawValue) }
    static var current: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: "appLanguage") ?? "es") ?? .es
    }
}

/// Tabla de cadenas propia: permite cambiar de idioma en Ajustes sin reiniciar la app.
/// Cada entrada: [español, galego, català, euskara].
enum L10n {
    static func t(_ key: String) -> String {
        guard let values = table[key] else { return key }
        let index: Int
        switch AppLanguage.current {
        case .es: index = 0
        case .gl: index = 1
        case .ca: index = 2
        case .eu: index = 3
        }
        return values.indices.contains(index) ? values[index] : values[0]
    }
    static func f(_ key: String, _ args: [CVarArg]) -> String {
        String(format: t(key), arguments: args)
    }
    static let table: [String: [String]] = [
        "appName": ["Siempre en el recuerdo", "Sempre no recordo", "Sempre en el record", "Beti oroimenean"],
        "tagline": ["Tarjetas, recuerdos y aniversarios en tu iPhone.",
                    "Tarxetas, recordos e aniversarios no teu iPhone.",
                    "Targetes, records i aniversaris al teu iPhone.",
                    "Txartelak, oroitzapenak eta urteurrenak zure iPhonean."],
        "addPerson": ["Añadir una persona", "Engadir unha persoa", "Afegir una persona", "Pertsona bat gehitu"],
        "emptyList": ["Todavía no hay recuerdos. Añade una persona o restaura una copia de la versión web.",
                      "Aínda non hai recordos. Engade unha persoa ou restaura unha copia da versión web.",
                      "Encara no hi ha records. Afegeix una persona o restaura una còpia de la versió web.",
                      "Oraindik ez dago oroitzapenik. Gehitu pertsona bat edo leheneratu web-bertsioaren kopia bat."],
        "edit": ["Editar", "Editar", "Edita", "Editatu"],
        "delete": ["Eliminar", "Eliminar", "Elimina", "Ezabatu"],
        "settingsAndBackup": ["Ajustes y copias de seguridad", "Axustes e copias de seguridade", "Configuració i còpies de seguretat", "Ezarpenak eta segurtasun-kopiak"],
        "settings": ["Ajustes", "Axustes", "Configuració", "Ezarpenak"],
        "language": ["Idioma", "Idioma", "Idioma", "Hizkuntza"],
        "languageHint": ["Elige el idioma de la app. Se aplica al momento, también a los avisos.",
                         "Escolle o idioma da app. Aplícase ao momento, tamén aos avisos.",
                         "Tria l'idioma de l'app. S'aplica a l'instant, també als avisos.",
                         "Aukeratu aplikazioaren hizkuntza. Berehala aplikatzen da, abisuetan ere."],
        "icloudCopy": ["Copia en iCloud", "Copia en iCloud", "Còpia a l'iCloud", "iCloud kopia"],
        "icloudExplain": ["Al guardar o cambiar un recuerdo, la app guarda también una copia en tu iCloud, en la carpeta de Siempre en el recuerdo. Solo tú puedes acceder a tu iCloud. Los vídeos también se copian a tu iCloud.",
                          "Ao gardar ou cambiar un recordo, a app garda tamén unha copia no teu iCloud, no cartafol de Sempre no recordo. Só ti podes acceder ao teu iCloud. Os vídeos tamén se copian ao teu iCloud.",
                          "En desar o canviar un record, l'app desa també una còpia al teu iCloud, a la carpeta de Sempre en el record. Només tu pots accedir al teu iCloud. Els vídeos també es copien al teu iCloud.",
                          "Oroitzapen bat gordetzean edo aldatzean, aplikazioak kopia bat gordetzen du zure iClouden, Beti oroimenean karpetan. Zuk bakarrik sar zaitezke zure iCloudera. Bideoak ere zure iCloudera kopiatzen dira."],
        "saveCloudNow": ["Guardar copia en iCloud ahora", "Gardar copia en iCloud agora", "Desa la còpia a l'iCloud ara", "Gorde iCloud kopia orain"],
        "restoreCloud": ["Restaurar copia de iCloud", "Restaurar copia de iCloud", "Restaura la còpia de l'iCloud", "Leheneratu iCloud kopia"],
        "backups": ["Copias de seguridad", "Copias de seguridade", "Còpies de seguretat", "Segurtasun-kopiak"],
        "backupsExplain": ["Los recuerdos se guardan en este iPhone y, si iCloud está disponible, también se guarda una copia en tu iCloud. No hay sincronización propia con la web. La copia exportada en JSON no incluye los vídeos; esos se copian a tu iCloud.",
                           "Os recordos gárdanse neste iPhone e, se iCloud está dispoñible, tamén se garda unha copia no teu iCloud. Non hai sincronización propia coa web. A copia exportada en JSON non inclúe os vídeos; eses cópianse ao teu iCloud.",
                           "Els records es desen en aquest iPhone i, si l'iCloud està disponible, també es desa una còpia al teu iCloud. No hi ha sincronització pròpia amb el web. La còpia exportada en JSON no inclou els vídeos; aquests es copien al teu iCloud.",
                           "Oroitzapenak iPhone honetan gordetzen dira eta, iCloud erabilgarri badago, kopia bat gordetzen da zure iClouden ere. Ez dago webarekin sinkronizazio propiorik. JSON esportatutako kopiatan ez daude bideoak; horiek zure iCloudera kopiatzen dira."],
        "exportCopy": ["Exportar copia", "Exportar copia", "Exporta la còpia", "Esportatu kopia"],
        "restoreCopy": ["Restaurar copia nativa o de la web", "Restaurar copia nativa ou da web", "Restaura la còpia nativa o del web", "Leheneratu kopia natiboa edo webekoa"],
        "restoreQuestion": ["¿Restaurar la copia? Los recuerdos con el mismo identificador se actualizarán; los demás se conservarán.",
                            "Restaurar a copia? Os recordos co mesmo identificador actualizaranse; os demais conservaranse.",
                            "Vols restaurar la còpia? Els records amb el mateix identificador s'actualitzaran; la resta es conservaran.",
                            "Kopia leheneratu? Identifikatzaile bera duten oroitzapenak eguneratuko dira; gainerakoak mantenduko dira."],
        "restore": ["Restaurar", "Restaurar", "Restaura", "Leheneratu"],
        "searchPerson": ["Buscar una persona", "Buscar unha persoa", "Cerca una persona", "Bilatu pertsona bat"],
        "deleteQuestion": ["¿Eliminar el recuerdo de %@?", "Eliminar o recordo de %@?", "Vols eliminar el record de %@?", "%@ren oroitzapena ezabatu?"],
        "info": ["Información", "Información", "Informació", "Informazioa"],
        "accept": ["Aceptar", "Aceptar", "D'acord", "Onartu"],
        "copyRestored": ["Copia restaurada.", "Copia restaurada.", "Còpia restaurada.", "Kopia leheneratuta."],
        "invalidCopy": ["Copia no válida o almacenamiento no disponible.",
                        "Copia non válida ou almacenamento non dispoñible.",
                        "Còpia no vàlida o emmagatzematge no disponible.",
                        "Kopia ez da baliozkoa edo biltegia ez dago erabilgarri."],
        "couldNotReadCopy": ["No se pudo leer la copia: %@", "Non se puido ler a copia: %@", "No s'ha pogut llegir la còpia: %@", "Ezin izan da kopia irakurri: %@"],
        "couldNotOpenFile": ["No se pudo abrir el archivo. No añadas cambios antes de recuperar una copia.",
                             "Non se puido abrir o arquivo. Non engadas cambios antes de recuperar unha copia.",
                             "No s'ha pogut obrir el fitxer. No afegeixis canvis abans de recuperar una còpia.",
                             "Ezin izan da fitxategia ireki. Ez gehitu aldaketarik kopia bat berreskuratu aurretik."],
        "cloudChecking": ["Comprobando iCloud…", "Comprobando iCloud…", "Comprovant l'iCloud…", "iCloud egiaztatzen…"],
        "cloudAvailable": ["iCloud está disponible. La copia se guarda automáticamente al cambiar un recuerdo.",
                           "iCloud está dispoñible. A copia gárdase automaticamente ao cambiar un recordo.",
                           "L'iCloud està disponible. La còpia es desa automàticament en canviar un record.",
                           "iCloud erabilgarri dago. Kopia automatikoki gordetzen da oroitzapen bat aldatzean."],
        "cloudUnavailableLong": ["iCloud no está disponible en este iPhone. Inicia sesión en iCloud y activa iCloud Drive para guardar la copia allí; mientras tanto, tus recuerdos siguen guardados en el iPhone.",
                                 "iCloud non está dispoñible neste iPhone. Inicia sesión en iCloud e activa iCloud Drive para gardar a copia alí; mentres tanto, os teus recordos seguen gardados no iPhone.",
                                 "L'iCloud no està disponible en aquest iPhone. Inicia sessió a l'iCloud i activa l'iCloud Drive per desar-hi la còpia; mentrestant, els teus records continuen desats a l'iPhone.",
                                 "iCloud ez dago erabilgarri iPhone honetan. Hasi saioa iClouden eta aktibatu iCloud Drive kopia han gordetzeko; bitartean, zure oroitzapenak iPhonean gordeta jarraitzen dute."],
        "cloudUnavailable": ["iCloud no está disponible en este iPhone. Tus recuerdos siguen guardados en el iPhone.",
                             "iCloud non está dispoñible neste iPhone. Os teus recordos seguen gardados no iPhone.",
                             "L'iCloud no està disponible en aquest iPhone. Els teus records continuen desats a l'iPhone.",
                             "iCloud ez dago erabilgarri iPhone honetan. Zure oroitzapenak iPhonean gordeta jarraitzen dute."],
        "nothingToSaveCloud": ["Todavía no hay recuerdos para guardar en iCloud.",
                               "Aínda non hai recordos para gardar en iCloud.",
                               "Encara no hi ha records per desar a l'iCloud.",
                               "Oraindik ez dago oroitzapenik iClouden gordetzeko."],
        "cloudSavedAt": ["Copia guardada en iCloud el %@.", "Copia gardada en iCloud o %@.", "Còpia desada a l'iCloud el %@.", "Kopia iClouden gordeta: %@."],
        "cloudSaved": ["Copia guardada en iCloud.", "Copia gardada en iCloud.", "Còpia desada a l'iCloud.", "Kopia iClouden gordeta."],
        "cloudSaveFailed": ["No se pudo guardar la copia en iCloud. Tus recuerdos siguen guardados en el iPhone.",
                            "Non se puido gardar a copia en iCloud. Os teus recordos seguen gardados no iPhone.",
                            "No s'ha pogut desar la còpia a l'iCloud. Els teus records continuen desats a l'iPhone.",
                            "Ezin izan da kopia iClouden gorde. Zure oroitzapenak iPhonean gordeta jarraitzen dute."],
        "cloudNotAvailableError": ["iCloud no está disponible en este iPhone.",
                                   "iCloud non está dispoñible neste iPhone.",
                                   "L'iCloud no està disponible en aquest iPhone.",
                                   "iCloud ez dago erabilgarri iPhone honetan."],
        "noCloudCopyYet": ["Todavía no hay una copia guardada en iCloud.",
                           "Aínda non hai unha copia gardada en iCloud.",
                           "Encara no hi ha cap còpia desada a l'iCloud.",
                           "Oraindik ez dago kopiarik gordeta iClouden."],
        "cloudDownloading": ["La copia de iCloud se está descargando. Espera unos segundos y vuelve a intentarlo.",
                             "A copia de iCloud estase descargando. Agarda uns segundos e volve intentalo.",
                             "La còpia de l'iCloud s'està descarregant. Espera uns segons i torna-ho a provar.",
                             "iCloud kopia deskargatzen ari da. Itxaron segundo batzuk eta saiatu berriro."],
        "allowNotifications": ["Recuerdo guardado. Para recibir avisos, permite las notificaciones en Ajustes.",
                               "Recordo gardado. Para recibir avisos, permite as notificacións en Axustes.",
                               "Record desat. Per rebre avisos, permet les notificacions a Configuració.",
                               "Oroitzapena gordeta. Abisuak jasotzeko, baimendu jakinarazpenak Ezarpenetan."],
        "todayRemember": ["Hoy recordamos a %@.", "Hoxe recordamos a %@.", "Avui recordem %@.", "Gaur %@ gogoratzen dugu."],
        "reminderScheduled": ["Aviso anual programado para %@.", "Aviso anual programado para %@.", "Avís anual programat per a %@.", "Urteroko abisua programatuta: %@."],
        "reminderFailed": ["El recuerdo está guardado, pero no se pudo programar su aviso: %@",
                           "O recordo está gardado, pero non se puido programar o seu aviso: %@",
                           "El record està desat, però no s'ha pogut programar l'avís: %@",
                           "Oroitzapena gordeta dago, baina ezin izan da abisua programatu: %@"],
        "personData": ["Datos de la persona", "Datos da persoa", "Dades de la persona", "Pertsonaren datuak"],
        "fullName": ["Nombre y apellidos", "Nome e apelidos", "Nom i cognoms", "Izen-abizenak"],
        "deathDate": ["Fecha de fallecimiento", "Data de falecemento", "Data de defunció", "Heriotza-data"],
        "relation": ["Relación contigo", "Relación contigo", "Relació amb tu", "Zurekiko harremana"],
        "cardAndWords": ["Tarjeta y palabras de recuerdo", "Tarxeta e palabras de recordo", "Targeta i paraules de record", "Txartela eta oroitzapen-hitzak"],
        "notesField": ["Texto transcrito o recuerdo personal", "Texto transcrito ou recordo persoal", "Text transcrit o record personal", "Testu transkribatua edo oroitzapen pertsonala"],
        "cardTextField": ["Texto reconocido de la tarjeta (editable)", "Texto recoñecido da tarxeta (editable)", "Text reconegut de la targeta (editable)", "Txarteleko testu ezagutua (editagarria)"],
        "takePhoto": ["Hacer fotografía", "Facer fotografía", "Fes una fotografia", "Argazkia atera"],
        "cameraUnavailable": ["Cámara no disponible.", "Cámara non dispoñible.", "Càmera no disponible.", "Kamera ez dago erabilgarri."],
        "recognizeText": ["Reconocer texto de la fotografía", "Recoñecer texto da fotografía", "Reconeix el text de la fotografia", "Argazkiko testua ezagutu"],
        "pickPhoto": ["Seleccionar fotografía de la tarjeta", "Seleccionar fotografía da tarxeta", "Selecciona la fotografia de la targeta", "Aukeratu txartelaren argazkia"],
        "removePhoto": ["Quitar fotografía", "Quitar fotografía", "Treu la fotografia", "Kendu argazkia"],
        "photoLoadFailed": ["No se pudo cargar la fotografía. Prueba con una imagen de menos de 20 MB.",
                            "Non se puido cargar a fotografía. Proba cunha imaxe de menos de 20 MB.",
                            "No s'ha pogut carregar la fotografia. Prova amb una imatge de menys de 20 MB.",
                            "Ezin izan da argazkia kargatu. Probatu 20 MB baino gutxiagoko irudi batekin."],
        "videoSection": ["Vídeo (opcional)", "Vídeo (opcional)", "Vídeo (opcional)", "Bideoa (aukerakoa)"],
        "videoExplain": ["Puedes añadir un vídeo a este recuerdo: elegirlo de Fotos o grabarlo con la cámara. Se guarda en tu iPhone y se copia a tu iCloud.",
                         "Podes engadir un vídeo a este recordo: elixilo de Fotos ou grabalo coa cámara. Gárdase no teu iPhone e cópiase ao teu iCloud.",
                         "Pots afegir un vídeo a aquest record: triar-lo de Fotos o gravar-lo amb la càmera. Es desa al teu iPhone i es copia al teu iCloud.",
                         "Bideo bat gehi diezaiokezu oroitzapen honi: Argazkiak aplikaziotik aukeratu edo kamerarekin grabatu. Zure iPhonean gordetzen da eta zure iCloudera kopiatzen da."],
        "pickVideo": ["Seleccionar vídeo de Fotos", "Seleccionar vídeo de Fotos", "Selecciona un vídeo de Fotos", "Aukeratu bideoa Argazkiak aplikaziotik"],
        "recordVideo": ["Grabar vídeo con la cámara", "Grabar vídeo coa cámara", "Grava un vídeo amb la càmera", "Grabatu bideoa kamerarekin"],
        "videoAdded": ["Vídeo añadido a este recuerdo.", "Vídeo engadido a este recordo.", "Vídeo afegit a aquest record.", "Bideoa oroitzapen honi gehituta."],
        "removeVideo": ["Quitar vídeo", "Quitar vídeo", "Treu el vídeo", "Kendu bideoa"],
        "videoLoadFailed": ["No se pudo cargar el vídeo. Prueba con otro vídeo.",
                            "Non se puido cargar o vídeo. Proba con outro vídeo.",
                            "No s'ha pogut carregar el vídeo. Prova amb un altre vídeo.",
                            "Ezin izan da bideoa kargatu. Probatu beste bideo batekin."],
        "playVideo": ["Reproducir vídeo del recuerdo", "Reproducir vídeo do recordo", "Reprodueix el vídeo del record", "Erreproduzitu oroitzapenaren bideoa"],
        "videoDownloading": ["El vídeo se está descargando de iCloud. Espera unos segundos y vuelve a abrir este recuerdo.",
                             "O vídeo estase descargando de iCloud. Agarda uns segundos e volve abrir este recordo.",
                             "El vídeo s'està descarregant de l'iCloud. Espera uns segons i torna a obrir aquest record.",
                             "Bideoa iCloudek deskargatzen ari da. Itxaron segundo batzuk eta ireki berriro oroitzapen hau."],
        "anniversary": ["Aniversario", "Aniversario", "Aniversari", "Urteurrena"],
        "remindYearly": ["Avisarme cada año", "Avisarme cada ano", "Avisa'm cada any", "Abisatu urtero"],
        "reminderTime": ["Hora del aviso", "Hora do aviso", "Hora de l'avís", "Abisuaren ordua"],
        "leapNote": ["El 29 de febrero se avisa únicamente en años bisiestos. Requiere permiso de notificaciones.",
                     "O 29 de febreiro avísase unicamente en anos bisestos. Require permiso de notificacións.",
                     "El 29 de febrer s'avisa únicament en anys de traspàs. Requereix permís de notificacions.",
                     "Otsailaren 29an bisurteetan bakarrik abisatzen da. Jakinarazpen-baimena behar du."],
        "saveMemory": ["Guardar recuerdo", "Gardar recordo", "Desa el record", "Gorde oroitzapena"],
        "cancel": ["Cancelar", "Cancelar", "Cancel·la", "Utzi"],
        "saving": ["Guardando", "Gardando", "Desant", "Gordetzen"],
        "save": ["Guardar", "Gardar", "Desa", "Gorde"],
        "couldNotSave": ["No se pudo guardar: %@", "Non se puido gardar: %@", "No s'ha pogut desar: %@", "Ezin izan da gorde: %@"],
        "couldNotComplete": ["No se pudo completar", "Non se puido completar", "No s'ha pogut completar", "Ezin izan da osatu"],
        "noTextFound": ["No se encontró texto.", "Non se atopou texto.", "No s'ha trobat text.", "Ez da testurik aurkitu."],
        "recognizeFailed": ["No se pudo reconocer el texto.", "Non se puido recoñecer o texto.", "No s'ha pogut reconèixer el text.", "Ezin izan da testua ezagutu."],
        "diedOn": ["Fallecimiento: %@", "Falecemento: %@", "Defunció: %@", "Heriotza: %@"],
        "nextAnniversary": ["Próximo aniversario: %@", "Próximo aniversario: %@", "Proper aniversari: %@", "Hurrengo urteurrena: %@"],
        "photoLabel": ["Fotografía del recordatorio de %@", "Fotografía do recordatorio de %@", "Fotografia del recordatori de %@", "%@ren oroitzapen-argazkia"],
        "reminderAt": ["Aviso solicitado a las %@", "Aviso solicitado ás %@", "Avís sol·licitat a les %@", "Abisua eskatuta: %@"],
        "noReminder": ["Sin aviso anual", "Sen aviso anual", "Sense avís anual", "Urteroko abisurik gabe"],
    ]
}

func tr(_ key: String) -> String { L10n.t(key) }
func trf(_ key: String, _ args: CVarArg...) -> String { L10n.f(key, args) }

// MARK: - Modelo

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
    /// Nombre del archivo de vídeo en Documents/Videos (y copia en iCloud). Opcional: compatibilidad con copias anteriores.
    var videoFileName: String? = nil
    /// Campo heredado de una prueba de audio de aviso, ya sin uso. Se mantiene opcional para no romper datos guardados.
    var reminderSoundFileName: String? = nil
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

/// Vídeo elegido de Fotos, copiado a un archivo temporal.
struct PickedMovie: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let ext = received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension
            let copy = FileManager.default.temporaryDirectory.appending(path: "video-\(UUID().uuidString).\(ext)")
            try FileManager.default.copyItem(at: received.file, to: copy)
            return PickedMovie(url: copy)
        }
    }
}

// MARK: - Archivos de vídeo

enum MediaFiles {
    static var videosDirectory: URL {
        let dir = URL.documentsDirectory.appending(path: "Videos")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
    static func videoURL(fileName: String) -> URL { videosDirectory.appending(path: fileName) }
    static func removeVideo(fileName: String?) {
        guard let fileName else { return }
        try? FileManager.default.removeItem(at: videoURL(fileName: fileName))
    }
    /// Copia un vídeo (de Fotos, cámara o temporal) a Documents/Videos con nombre estable del recuerdo.
    static func storeVideo(from source: URL, recordID: UUID) throws -> String {
        let ext = source.pathExtension.isEmpty ? "mov" : source.pathExtension.lowercased()
        let fileName = "\(recordID.uuidString).\(ext)"
        let destination = videoURL(fileName: fileName)
        if source.standardizedFileURL != destination.standardizedFileURL {
            try? FileManager.default.removeItem(at: destination)
            try FileManager.default.copyItem(at: source, to: destination)
        }
        return fileName
    }
}

// MARK: - Archivo de recuerdos

@MainActor final class Archive: ObservableObject {
    @Published var records: [Recuerdo] = []
    @Published var message = ""
    @Published var cloudStatus = L10n.t("cloudChecking")
    private var loadFailed = false
    private let url = URL.documentsDirectory.appending(path: "recuerdos.json")
    private let cloudContainerID = "iCloud.org.benxamin.siempreenelrecuerdo"
    private let cloudFileName = "mis-recuerdos-icloud.json"
    init() {
        if FileManager.default.fileExists(atPath: url.path) {
            do { records = try JSONDecoder().decode([Recuerdo].self, from: Data(contentsOf: url)) }
            catch { loadFailed = true; message = L10n.t("couldNotOpenFile") }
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
        if let old = records.first(where: { $0.id == record.id }) {
            if old.videoFileName != record.videoFileName { MediaFiles.removeVideo(fileName: old.videoFileName) }
        }
        try commit(records.filter { $0.id != record.id } + [record])
        await schedule(record)
        await backupToCloud()
    }
    func delete(_ record: Recuerdo) throws {
        try commit(records.filter { $0.id != record.id })
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [record.id.uuidString])
        MediaFiles.removeVideo(fileName: record.videoFileName)
        Task { await backupToCloud() }
    }
    private func cloudDocumentsURL() async -> URL? {
        let containerID = cloudContainerID
        return await Task.detached(priority: .utility) {
            guard FileManager.default.ubiquityIdentityToken != nil,
                  let container = FileManager.default.url(forUbiquityContainerIdentifier: containerID) else { return nil }
            return container.appending(path: "Documents")
        }.value
    }
    private func cloudBackupURL() async -> URL? {
        guard let documents = await cloudDocumentsURL() else { return nil }
        return documents.appending(path: cloudFileName)
    }
    func checkCloud() async {
        if await cloudBackupURL() != nil {
            cloudStatus = L10n.t("cloudAvailable")
        } else {
            cloudStatus = L10n.t("cloudUnavailableLong")
        }
    }
    func backupToCloud(manual: Bool = false) async {
        guard !records.isEmpty else {
            if manual { message = L10n.t("nothingToSaveCloud") }
            return
        }
        guard let documents = await cloudDocumentsURL() else {
            cloudStatus = L10n.t("cloudUnavailable")
            if manual { message = cloudStatus }
            return
        }
        let destination = documents.appending(path: cloudFileName)
        let videoNames = records.compactMap(\.videoFileName)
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
                // Copia también los vídeos a iCloud (Documents/Videos), sin bloquear la copia principal si falla.
                let cloudVideos = documents.appending(path: "Videos")
                try? FileManager.default.createDirectory(at: cloudVideos, withIntermediateDirectories: true)
                for name in videoNames {
                    let local = MediaFiles.videoURL(fileName: name)
                    let remote = cloudVideos.appending(path: name)
                    guard FileManager.default.fileExists(atPath: local.path) else { continue }
                    var coordError: NSError?
                    NSFileCoordinator().coordinate(writingItemAt: remote, options: .forReplacing, error: &coordError) { coordinatedURL in
                        try? FileManager.default.removeItem(at: coordinatedURL)
                        try? FileManager.default.copyItem(at: local, to: coordinatedURL)
                    }
                }
            }.value
            let when = Date().formatted(.dateTime.day().month(.wide).year().hour().minute().locale(AppLanguage.current.locale))
            cloudStatus = L10n.f("cloudSavedAt", [when])
            if manual { message = L10n.t("cloudSaved") }
        } catch {
            cloudStatus = L10n.t("cloudSaveFailed")
            if manual { message = cloudStatus }
        }
    }
    /// Si un vídeo no está en el iPhone pero sí en iCloud, pide su descarga y lo copia al contenedor local.
    func fetchVideoFromCloud(fileName: String) async -> Bool {
        let local = MediaFiles.videoURL(fileName: fileName)
        if FileManager.default.fileExists(atPath: local.path) { return true }
        guard let documents = await cloudDocumentsURL() else { return false }
        let remote = documents.appending(path: "Videos").appending(path: fileName)
        return await Task.detached(priority: .utility) {
            guard FileManager.default.fileExists(atPath: remote.path) else { return false }
            if FileManager.default.isUbiquitousItem(at: remote) {
                let values = try? remote.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey])
                if values?.ubiquitousItemDownloadingStatus != .current {
                    try? FileManager.default.startDownloadingUbiquitousItem(at: remote)
                    return false
                }
            }
            var coordinationError: NSError?
            var copied = false
            NSFileCoordinator().coordinate(readingItemAt: remote, options: [], error: &coordinationError) { coordinatedURL in
                copied = (try? FileManager.default.copyItem(at: coordinatedURL, to: local)) != nil
            }
            return copied
        }.value
    }
    func cloudBackupData() async throws -> Data {
        guard let source = await cloudBackupURL() else {
            throw NSError(domain: "SiempreEnElRecuerdo", code: 1, userInfo: [NSLocalizedDescriptionKey: L10n.t("cloudNotAvailableError")])
        }
        return try await Task.detached(priority: .utility) {
            guard FileManager.default.fileExists(atPath: source.path) else {
                throw NSError(domain: "SiempreEnElRecuerdo", code: 2, userInfo: [NSLocalizedDescriptionKey: L10n.t("noCloudCopyYet")])
            }
            if FileManager.default.isUbiquitousItem(at: source) {
                let values = try source.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey])
                if values.ubiquitousItemDownloadingStatus != .current {
                    try FileManager.default.startDownloadingUbiquitousItem(at: source)
                    throw NSError(domain: "SiempreEnElRecuerdo", code: 3, userInfo: [NSLocalizedDescriptionKey: L10n.t("cloudDownloading")])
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
                message = L10n.t("allowNotifications")
                return
            }
            var components = Calendar.current.dateComponents([.month, .day], from: record.date)
            components.hour = record.hour ?? 9; components.minute = record.minute ?? 0
            let content = UNMutableNotificationContent()
            content.title = L10n.t("appName")
            content.body = L10n.f("todayRemember", [record.name])
            content.sound = .default
            try await center.add(UNNotificationRequest(identifier: record.id.uuidString, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true)))
            message = L10n.f("reminderScheduled", [record.name])
        } catch { message = L10n.f("reminderFailed", [error.localizedDescription]) }
    }
    /// Al cambiar de idioma, reprograma los avisos para que suenen en el idioma elegido.
    func rescheduleAll() async {
        for record in records where record.reminder { await schedule(record) }
        message = ""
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
        for record in decoded {
            if let video = record.videoFileName { _ = await fetchVideoFromCloud(fileName: video) }
            await schedule(record)
        }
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

// MARK: - Vistas

@main struct RecuerdoApp: App {
    @StateObject private var archive = Archive()
    @AppStorage("appLanguage") private var language = AppLanguage.es.rawValue
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(archive)
                .environment(\.locale, (AppLanguage(rawValue: language) ?? .es).locale)
        }
    }
}
struct ContentView: View {
    @EnvironmentObject private var archive: Archive
    @AppStorage("appLanguage") private var language = AppLanguage.es.rawValue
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
                    Text(tr("tagline"))
                    Button(tr("addPerson"), systemImage: "plus") { editor = Recuerdo(name: "", date: Date()) }
                        .font(.headline)
                }
                if archive.records.isEmpty { Text(tr("emptyList")) }
                ForEach(filtered) { record in
                    NavigationLink(record.name) { DetailView(record: archive.records.first(where: { $0.id == record.id }) ?? record, edit: { editor = archive.records.first(where: { $0.id == record.id }) ?? record }, remove: { deleting = record }) }
                        .accessibilityAction(named: Text(tr("edit"))) { editor = record }
                        .accessibilityAction(named: Text(tr("delete"))) { deleting = record }
                }
                NavigationLink(tr("settingsAndBackup")) { SettingsView(pendingImport: $pendingImport, exporting: $exporting, importing: $importing, file: $file) }
            }
            .navigationTitle(tr("appName"))
            .task { await archive.checkCloud(); await archive.backupToCloud() }
            .searchable(text: $search, prompt: tr("searchPerson"))
            .sheet(item: $editor) { record in
                EditorView(record: record)
                    .environmentObject(archive)
                    .environment(\.locale, (AppLanguage(rawValue: language) ?? .es).locale)
            }
            .confirmationDialog(trf("deleteQuestion", deleting?.name ?? ""), isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
                Button(tr("delete"), role: .destructive) {
                    if let record = deleting { do { try archive.delete(record) } catch { archive.message = error.localizedDescription } }; deleting = nil
                }
            }
            .alert(tr("info"), isPresented: Binding(get: { !archive.message.isEmpty }, set: { if !$0 { archive.message = "" } })) { Button(tr("accept")) { archive.message = "" } } message: { Text(archive.message) }
            .fileExporter(isPresented: $exporting, document: file, contentType: .json, defaultFilename: "mis-recuerdos-nativa") { result in if case .failure(let error) = result { archive.message = error.localizedDescription } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                do {
                    let url = try result.get(); let access = url.startAccessingSecurityScopedResource(); defer { if access { url.stopAccessingSecurityScopedResource() } }
                    let bytes = try Data(contentsOf: url)
                    guard bytes.count <= 100 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
                    pendingImport = bytes
                } catch { archive.message = trf("couldNotReadCopy", error.localizedDescription) }
            }
            .confirmationDialog(tr("restoreQuestion"), isPresented: Binding(get: { pendingImport != nil }, set: { if !$0 { pendingImport = nil } }), titleVisibility: .visible) {
                Button(tr("restore")) {
                    if let bytes = pendingImport { Task { do { try await archive.restore(bytes); if archive.message.isEmpty { archive.message = tr("copyRestored") } } catch { archive.message = tr("invalidCopy") } } }; pendingImport = nil
                }
            }
        }
    }
}
struct SettingsView: View {
    @EnvironmentObject private var archive: Archive
    @AppStorage("appLanguage") private var language = AppLanguage.es.rawValue
    @Binding var pendingImport: Data?
    @Binding var exporting: Bool
    @Binding var importing: Bool
    @Binding var file: JSONFile
    var body: some View {
        Form {
            Section(tr("language")) {
                Picker(tr("language"), selection: $language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.displayName).tag(lang.rawValue)
                    }
                }
                .pickerStyle(.inline)
                .onChange(of: language) { _, _ in
                    Task { await archive.checkCloud(); await archive.rescheduleAll() }
                }
                Text(tr("languageHint"))
            }
            Section(tr("icloudCopy")) {
                Text(tr("icloudExplain"))
                Text(archive.cloudStatus)
                Button(tr("saveCloudNow")) { Task { await archive.backupToCloud(manual: true) } }
                Button(tr("restoreCloud")) {
                    Task {
                        do { pendingImport = try await archive.cloudBackupData() }
                        catch { archive.message = error.localizedDescription }
                    }
                }
            }
            Section(tr("backups")) {
                Text(tr("backupsExplain"))
                Button(tr("exportCopy")) {
                    do { file = JSONFile(data: try JSONEncoder().encode(Backup(records: archive.records))); exporting = true }
                    catch { archive.message = error.localizedDescription }
                }
                Button(tr("restoreCopy")) { importing = true }
            }
        }
        .navigationTitle(tr("settings"))
        .confirmationDialog(tr("restoreQuestion"), isPresented: Binding(get: { pendingImport != nil }, set: { if !$0 { pendingImport = nil } }), titleVisibility: .visible) {
            Button(tr("restore")) {
                if let bytes = pendingImport { Task { do { try await archive.restore(bytes); if archive.message.isEmpty { archive.message = tr("copyRestored") } } catch { archive.message = tr("invalidCopy") } } }; pendingImport = nil
            }
        }
    }
}

struct EditorView: View {
    @EnvironmentObject var archive: Archive
    @Environment(\.dismiss) var dismiss
    @AppStorage("appLanguage") private var language = AppLanguage.es.rawValue
    @State var record: Recuerdo
    @State private var selected: PhotosPickerItem?
    @State private var selectedVideo: PhotosPickerItem?
    @State private var camera = false
    @State private var videoCamera = false
    @State private var time = Date()
    @State private var busy = false
    @State private var errorText = ""
    var body: some View {
        NavigationStack {
            Form {
                Section(tr("personData")) {
                    TextField(tr("fullName"), text: $record.name)
                    DatePicker(tr("deathDate"), selection: $record.date, in: ...Date(), displayedComponents: .date)
                    TextField(tr("relation"), text: $record.relation)
                }
                Section(tr("cardAndWords")) {
                    TextField(tr("notesField"), text: $record.notes, axis: .vertical).lineLimit(5...15)
                    TextField(tr("cardTextField"), text: Binding(get: { record.cardText ?? "" }, set: { record.cardText = $0 }), axis: .vertical)
                    Button(tr("takePhoto")) { if UIImagePickerController.isSourceTypeAvailable(.camera) { camera = true } else { errorText = tr("cameraUnavailable") } }
                    if record.photo != nil { Button(tr("recognizeText")) { recognize() }.disabled(busy) }
                    PhotosPicker(selection: $selected, matching: .images) { Label(tr("pickPhoto"), systemImage: "photo") }
                    if record.photo != nil { Button(tr("removePhoto"), role: .destructive) { record.photo = nil; selected = nil } }
                }
                Section(tr("videoSection")) {
                    Text(tr("videoExplain"))
                    if record.videoFileName != nil {
                        Label(tr("videoAdded"), systemImage: "video.fill")
                        Button(tr("removeVideo"), role: .destructive) { record.videoFileName = nil; selectedVideo = nil }
                    }
                    PhotosPicker(selection: $selectedVideo, matching: .videos) { Label(tr("pickVideo"), systemImage: "film") }
                    Button(tr("recordVideo")) { if UIImagePickerController.isSourceTypeAvailable(.camera) { videoCamera = true } else { errorText = tr("cameraUnavailable") } }
                }
                Section(tr("anniversary")) {
                    Toggle(tr("remindYearly"), isOn: $record.reminder)
                    if record.reminder {
                        DatePicker(tr("reminderTime"), selection: $time, displayedComponents: .hourAndMinute)
                    }
                    Text(tr("leapNote"))
                }
            }
            .navigationTitle(tr("saveMemory"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("cancel")) { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) { Button(busy ? tr("saving") : tr("save")) {
                    record.hour = Calendar.current.component(.hour, from: time); record.minute = Calendar.current.component(.minute, from: time)
                    busy = true; record.name = record.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    Task { do { try await archive.save(record); dismiss() } catch { errorText = trf("couldNotSave", error.localizedDescription); busy = false } }
                }.disabled(busy || record.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
            }
            .onAppear { time = Calendar.current.date(bySettingHour: record.hour ?? 9, minute: record.minute ?? 0, second: 0, of: Date()) ?? Date() }
            .sheet(isPresented: $camera) { CameraView(mode: .photo, completion: { image in record.photo = image?.jpegData(compressionQuality: 0.75); camera = false }) }
            .sheet(isPresented: $videoCamera) {
                CameraView(mode: .video, completion: { _ in }, videoCompletion: { url in
                    videoCamera = false
                    guard let url else { return }
                    do { record.videoFileName = try MediaFiles.storeVideo(from: url, recordID: record.id) }
                    catch { errorText = tr("videoLoadFailed") }
                })
            }
            .onChange(of: selected) { _, item in
                guard let item else { return }
                busy = true
                Task {
                    do {
                        guard let bytes = try await item.loadTransferable(type: Data.self), bytes.count <= 20 * 1024 * 1024, let image = UIImage(data: bytes), let jpeg = image.jpegData(compressionQuality: 0.75) else { throw CocoaError(.fileReadCorruptFile) }
                        record.photo = jpeg
                    } catch { errorText = tr("photoLoadFailed") }
                    busy = false
                }
            }
            .onChange(of: selectedVideo) { _, item in
                guard let item else { return }
                busy = true
                Task {
                    do {
                        guard let movie = try await item.loadTransferable(type: PickedMovie.self) else { throw CocoaError(.fileReadCorruptFile) }
                        record.videoFileName = try MediaFiles.storeVideo(from: movie.url, recordID: record.id)
                    } catch { errorText = tr("videoLoadFailed") }
                    busy = false
                }
            }
            .alert(tr("couldNotComplete"), isPresented: Binding(get: { !errorText.isEmpty }, set: { if !$0 { errorText = "" } })) { Button(tr("accept")) { errorText = "" } } message: { Text(errorText) }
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
                let wanted = ["es-ES", "gl-ES", "ca-ES", "eu-ES", "en-US"]
                let supported = (try? VNRecognizeTextRequest.supportedRecognitionLanguages(for: .accurate, revision: VNRecognizeTextRequest.currentRevision)) ?? []
                let usable = wanted.filter { supported.contains($0) }
                request.recognitionLanguages = usable.isEmpty ? ["es-ES", "en-US"] : usable
                try VNImageRequestHandler(data: data, options: [:]).perform([request])
                let result = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
                if result.isEmpty { errorText = tr("noTextFound") } else { record.cardText = result }
            } catch { errorText = tr("recognizeFailed") }
        }
    }
}
struct DetailView: View {
    @EnvironmentObject private var archive: Archive
    @AppStorage("appLanguage") private var language = AppLanguage.es.rawValue
    var record: Recuerdo
    var edit: () -> Void
    var remove: () -> Void
    @State private var player: AVPlayer?
    @State private var videoMissing = false
    private var dateText: (Date) -> String {
        { $0.formatted(.dateTime.day().month(.wide).year().locale(AppLanguage.current.locale)) }
    }
    var body: some View {
        List {
            Text(record.name).accessibilityAddTraits(.isHeader)
            if !record.relation.isEmpty { Text(record.relation) }
            Text(trf("diedOn", dateText(record.date)))
            Text(trf("nextAnniversary", dateText(record.nextAnniversary)))
            if let data = record.photo, let image = UIImage(data: data) { Image(uiImage: image).resizable().scaledToFit().accessibilityLabel(trf("photoLabel", record.name)) }
            if record.videoFileName != nil {
                if let player {
                    VideoPlayer(player: player)
                        .frame(minHeight: 240)
                        .accessibilityLabel(tr("playVideo"))
                } else if videoMissing {
                    Text(tr("videoDownloading"))
                }
            }
            if let text = record.cardText, !text.isEmpty { Text(text).textSelection(.enabled) }
            if !record.notes.isEmpty { Text(record.notes).textSelection(.enabled) }
            Text(record.reminder ? trf("reminderAt", String(format: "%d:%02d", record.hour ?? 9, record.minute ?? 0)) : tr("noReminder"))
            Button(tr("edit"), action: edit).font(.headline)
            Button(tr("delete"), role: .destructive, action: remove)
        }
        .navigationTitle(record.name)
        .task {
            guard let name = record.videoFileName else { return }
            let local = MediaFiles.videoURL(fileName: name)
            if FileManager.default.fileExists(atPath: local.path) {
                player = AVPlayer(url: local)
            } else if await archive.fetchVideoFromCloud(fileName: name) {
                player = AVPlayer(url: local)
            } else {
                videoMissing = true
            }
        }
        .onDisappear { player?.pause() }
    }
}
struct CameraView: UIViewControllerRepresentable {
    enum Mode { case photo, video }
    @Environment(\.dismiss) var dismiss
    var mode: Mode
    var completion: (UIImage?) -> Void
    var videoCompletion: ((URL?) -> Void)? = nil
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        if mode == .video {
            picker.mediaTypes = [UTType.movie.identifier]
            picker.videoQuality = .typeHigh
            picker.videoMaximumDuration = 600
        }
        return picker
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var parent: CameraView
        init(_ parent: CameraView) { self.parent = parent }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.videoCompletion?(nil)
            parent.dismiss()
        }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if parent.mode == .video {
                parent.videoCompletion?(info[.mediaURL] as? URL)
            } else if let image = info[.originalImage] as? UIImage {
                parent.completion(image)
            }
            parent.dismiss()
        }
    }
}
