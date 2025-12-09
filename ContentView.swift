import SwiftUI
import Combine
import MapKit
import UserNotifications

fileprivate struct L10n {
    let lang: String
    func text(_ en: String, _ it: String) -> String { lang == "it" ? it : en }
}

struct Course: Identifiable, Hashable {
    let id = UUID()
    let nameEn: String
    let nameIt: String
    let isEnglish: Bool
    func name(_ lang: String) -> String { lang == "it" ? nameIt : nameEn }
}

struct ContentView: View {
    @State private var selectedTab: Tab = .home
    @AppStorage("appLanguage") private var appLanguage: String = "en"

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label(L10n(lang: appLanguage).text("Home", "Home"), systemImage: "house.fill")
                }
                .tag(Tab.home)

            ChecklistView()
                .tabItem {
                    Label(L10n(lang: appLanguage).text("Checklist", "Lista"), systemImage: "checkmark.square")
                }
                .tag(Tab.checklist)

            DeadlinesView()
                .tabItem {
                    Label(L10n(lang: appLanguage).text("Deadlines", "Scadenze"), systemImage: "calendar.badge.clock")
                }
                .tag(Tab.deadlines)

            ExploreView()
                .tabItem {
                    Label(L10n(lang: appLanguage).text("Explore", "Esplora"), systemImage: "safari.fill")
                }
                .tag(Tab.explore)

            HistoryView()
                .tabItem {
                    Label(L10n(lang: appLanguage).text("Activity", "Attività"), systemImage: "clock.fill")
                }
                .tag(Tab.history)

            MapServicesView()
                .tabItem {
                    Label(L10n(lang: appLanguage).text("Map", "Mappa"), systemImage: "map.fill")
                }
                .tag(Tab.map)

            SettingsView()
                .tabItem {
                    Label(L10n(lang: appLanguage).text("Settings", "Impostazioni"), systemImage: "gearshape.fill")
                }
                .tag(Tab.settings)
        }
        .background(LinearGradient(colors: [Color(.systemBackground), Color(.secondarySystemBackground)], startPoint: .top, endPoint: .bottom))
        .tint(.blue)
    }
}

enum Tab {
    case home, checklist, deadlines, explore, history, map, settings
}

final class PinnedItemsStore: ObservableObject {
    static let shared = PinnedItemsStore()
    private let fileName = "pinned_items.json"

    @Published var pinned: [UUID] = [] {
        didSet {
            savePinned()
        }
    }

    private init() {
        self.pinned = loadPinned()
    }

    func isPinned(_ id: UUID) -> Bool { pinned.contains(id) }

    func toggle(_ id: UUID) {
        if let idx = pinned.firstIndex(of: id) {
            pinned.remove(at: idx)
        } else {
            pinned.append(id)
        }
        // didSet on `pinned` will sync to disk
    }

    // MARK: - Persistence Helpers
    private func documentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    private func pinnedFileURL() -> URL {
        documentsDirectory().appendingPathComponent(fileName)
    }
    private func loadPinned() -> [UUID] {
        let url = pinnedFileURL()
        guard let data = try? Data(contentsOf: url) else { return [] }
        if let raw = try? JSONDecoder().decode([String].self, from: data) {
            return raw.compactMap { UUID(uuidString: $0) }
        }
        return []
    }
    private func savePinned() {
        let url = pinnedFileURL()
        let raw = pinned.map { $0.uuidString }
        if let data = try? JSONEncoder().encode(raw) {
            try? data.write(to: url, options: [.atomic, .completeFileProtection])
        }
    }
}

struct HomeView: View {
    @StateObject private var checklist = ChecklistViewModel.shared
    @StateObject private var pinned = PinnedItemsStore.shared
    @AppStorage("appLanguage") private var appLanguage: String = "en"
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    ZStack(alignment: .leading) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(L10n(lang: appLanguage).text("Welcome to Campania", "Benvenuto in Campania"))
                                .font(.system(size: 34, weight: .bold))
                            Text(L10n(lang: appLanguage).text("Your companion for settling into Naples and the region.", "La tua guida per ambientarti a Napoli e in regione."))
                                .foregroundStyle(.secondary)
                            NavigationLink(L10n(lang: appLanguage).text("Start your setup checklist", "Inizia la lista iniziale")) {
                                ChecklistView()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.blue)
                            .padding(.top, 4)
                        }
                        .padding(.horizontal)
                        .padding(.top, 24)
                        .padding(.bottom, 20)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 6)
                    .background(.ultraThinMaterial)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 16)
                    
                    if !pinned.pinned.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L10n(lang: appLanguage).text("Pinned", "Appuntati"))
                                .font(.footnote.smallCaps())
                                .foregroundStyle(.secondary)
                                .padding(.horizontal)
                            LazyVStack(spacing: 12) {
                                ForEach(pinned.pinned, id: \.self) { id in
                                    if let item = checklist.items.first(where: { $0.id == id }) {
                                        NavigationLink {
                                            ChecklistDetailView(item: item, toggle: { checklist.toggle(item) })
                                        } label: {
                                            HStack(alignment: .top, spacing: 12) {
                                                Image(systemName: "pin.fill")
                                                    .foregroundStyle(.blue)
                                                VStack(alignment: .leading, spacing: 6) {
                                                    Text(item.localizedTitle(appLanguage))
                                                        .font(.headline)
                                                        .lineLimit(1)
                                                        .truncationMode(.tail)
                                                    Text(item.localizedDetails(appLanguage))
                                                        .font(.subheadline)
                                                        .foregroundStyle(.secondary)
                                                        .lineLimit(2)
                                                        .truncationMode(.tail)
                                                }
                                            }
                                            .padding(.vertical, 10)
                                            .frame(minHeight: 72)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .background(.thinMaterial)
                                            .clipShape(RoundedRectangle(cornerRadius: 18))
                                            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                                        }
                                        .buttonStyle(.plain)
                                        .padding(.horizontal)
                                    }
                                }
                            }
                        }
                        .padding(.top, 24)
                        .padding(.vertical, 8)
                        .background(Color(.systemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                    }
                    
                    Spacer(minLength: 0)
                }
            }
            .padding(.bottom, 24)
            .navigationTitle(L10n(lang: appLanguage).text("Home", "Home"))
        }
    }
}

struct ChecklistItem: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var details: String
    var isCompleted: Bool
    var resources: [URL]? = nil

    init(id: UUID = UUID(), title: String, details: String, isCompleted: Bool = false, resources: [URL]? = nil) {
        self.id = id
        self.title = title
        self.details = details
        self.isCompleted = isCompleted
        self.resources = resources
    }

    func localizedTitle(_ lang: String) -> String {
        if lang == "it" {
            switch title {
            case "First Day Essentials": return "Essenziali del primo giorno"
            case "Codice Fiscale (Tax Code)": return "Codice Fiscale"
            case "University Enrollment": return "Immatricolazione"
            case "Residence Permit": return "Permesso di soggiorno"
            case "ISEE Certificate": return "Certificato ISEE"
            case "Scholarships": return "Borse di studio"
            case "Transport Pass": return "Abbonamento trasporti"
            case "Hospitality & Residenza": return "Ospitalità e residenza"
            case "Housing & Renting": return "Alloggio e affitto"
            case "Open a Bank Account": return "Aprire un conto bancario"
            case "Mensa & Kitchens": return "Mensa e cucine"
            case "Apple Developer Academy": return "Apple Developer Academy"
            default: return title
            }
        }
        return title
    }

    func localizedDetails(_ lang: String) -> String {
        if lang == "it" {
            switch details {
            case "Emergency numbers, key phrases, and local tips to get oriented.":
                return "Numeri di emergenza, frasi utili e consigli locali per orientarti."
            case "Apply at Agenzia delle Entrate. Bring passport and address details.":
                return "Richiedi presso l'Agenzia delle Entrate. Porta passaporto e indirizzo."
            case "Complete enrollment, student card, and international office steps.":
                return "Completa immatricolazione, tessera studente e passaggi con l'ufficio internazionale."
            case "Book appointment, fill the kit, bring photos and required documents.":
                return "Prenota appuntamento, compila il kit, porta foto e documenti richiesti."
            case "Request ISEE for benefits. Prepare income and residency documents.":
                return "Richiedi l'ISEE per agevolazioni. Prepara documenti di reddito e residenza."
            case "Check regional/university calls, requirements, and deadlines.":
                return "Controlla bandi regionali/universitari, requisiti e scadenze."
            case "Get a UNICO Campania pass for metro/bus with student discounts.":
                return "Ottieni un abbonamento UNICO Campania per metro/bus con sconti studenti."
            case "Register your residenza with the Comune if eligible.":
                return "Registra la residenza presso il Comune se idoneo."
            case "Review contracts, deposits, and differenziata (waste sorting).":
                return "Rivedi contratti, depositi e raccolta differenziata."
            case "Bring ID, Codice Fiscale, and proof of address if required.":
                return "Porta documento, Codice Fiscale e prova di indirizzo se richiesta."
            case "Apply for cafeteria access and link your student card.":
                return "Richiedi accesso alla mensa e collega la tessera studente."
            case "Check application, orientation, and campus access info.":
                return "Controlla domanda, orientamento e informazioni di accesso al campus."
            default:
                return details
            }
        }
        return details
    }
    
    func generalInfo(_ lang: String) -> String? {
        let it = lang == "it"
        switch title {
        case "First Day Essentials":
            return it ? "Inizia salvando i numeri utili: 112 (emergenze), 118 (sanitaria), 115 (vigili del fuoco). Porta con te un documento e il Codice Fiscale quando lo otterrai. Raccogli contatti dell'alloggio, dell'ateneo (International Office) e del tuo consolato. Impara alcune frasi base in italiano per chiedere indicazioni o aiuto. Verifica orari di uffici pubblici e trasporti locali." : "Start by saving key numbers: 112 (general emergencies), 118 (medical), 115 (fire). Keep ID with you and your Codice Fiscale once obtained. Collect contacts for housing, your university (International Office), and your consulate. Learn a few basic Italian phrases for directions or help. Check public office hours and local transport schedules."
        case "Codice Fiscale (Tax Code)":
            return it ? "Il Codice Fiscale è rilasciato dall'Agenzia delle Entrate. Procedura: (1) verifica l'ufficio e gli orari, (2) prepara passaporto e indirizzo, (3) compila il modulo allo sportello, (4) ritira o ricevi il codice. Alcuni consolati lo rilasciano prima dell'arrivo. È necessario per banca, contratti, sanità e iscrizioni." : "The Codice Fiscale is issued by the Agenzia delle Entrate. Steps: (1) find your local office and hours, (2) bring your passport and address, (3) fill the form at the desk, (4) collect/receive the code. Some consulates issue it pre-arrival. It's required for banking, contracts, healthcare, and enrollments."
        case "University Enrollment":
            return it ? "Segui le istruzioni del tuo ateneo: (1) pre-immatricolazione/registrazione online, (2) consegna documenti (passaporto, Codice Fiscale, permesso di soggiorno se richiesto), (3) pagamento tasse, (4) ritiro tessera studente. L'International Office supporta studenti internazionali su visti, traduzioni e riconoscimenti." : "Follow your university's steps: (1) pre-enrollment/online registration, (2) submit documents (passport, Codice Fiscale, residence permit if required), (3) pay fees, (4) collect student card. The International Office supports international students with visas, translations, and recognition."
        case "Residence Permit":
            return it ? "Per il permesso di soggiorno: (1) ritira il kit postale o verifica se devi andare in Questura, (2) prepara passaporto, fototessere, assicurazione (se necessaria), documenti del motivo (studio/lavoro), (3) invia la domanda e conserva la ricevuta, (4) vai all'appuntamento per impronte e ritiro. Controlla i tempi e le istruzioni della Questura competente." : "For the residence permit: (1) get the postal kit or check if you must apply at the Questura, (2) prepare passport, ID photos, insurance (if needed), documents for your reason (study/work), (3) submit and keep the receipt, (4) attend fingerprinting and collect the permit. Check timing and instructions from your provincial Questura."
        case "ISEE Certificate":
            return it ? "L'ISEE serve per agevolazioni. Procedura: (1) raccogli documenti reddituali e familiari (anche dal Paese d'origine, tradotti/legalizzati se necessario), (2) prenota un CAF o usa i servizi INPS, (3) ottieni la certificazione ISEE, (4) usala per borse, riduzioni e servizi. Verifica scadenze e aggiornamenti normativi." : "ISEE is used to access benefits. Steps: (1) gather income and household documents (from home country as needed, translated/legalized), (2) book a CAF or use INPS services, (3) obtain the ISEE certificate, (4) use it for scholarships, reductions, and services. Check deadlines and regulation updates."
        case "Scholarships":
            return it ? "ADISURC gestisce borse di studio in Campania. Procedura tipica: (1) leggi il bando su ADISURC, (2) verifica requisiti (ISEE/merito), (3) prepara documenti e invia domanda sulla piattaforma indicata, (4) controlla graduatorie e scadenze per ricorsi o integrazioni." : "ADISURC manages scholarships in Campania. Typical process: (1) read the call on ADISURC, (2) check requirements (ISEE/merit), (3) prepare documents and apply via the indicated portal, (4) track rankings and deadlines for appeals or integrations."
        case "Transport Pass":
            return it ? "Per UNICO Campania: (1) verifica la tipologia di abbonamento e sconti studenti, (2) prepara documento e tessera studente (se richiesta), (3) richiedi/renova online o presso rivenditori autorizzati, (4) valida il titolo di viaggio prima di ogni corsa." : "For UNICO Campania: (1) check the pass type and student discounts, (2) prepare ID and student card (if required), (3) apply/renew online or at authorized retailers, (4) validate your ticket/pass before each ride."
        case "Hospitality & Residenza":
            return it ? "Per la residenza: (1) prepara contratto d'affitto o dichiarazione di ospitalità, (2) presenta domanda al Comune, (3) attendi eventuale verifica della Polizia Locale, (4) ricevi la conferma di residenza. Informati su tempi e documenti richiesti dal tuo Comune (es. Napoli)." : "For residency: (1) prepare your rental contract or hospitality declaration, (2) submit your request to the Comune, (3) wait for a possible Local Police verification, (4) receive residency confirmation. Check timelines and required documents at your Comune (e.g., Naples)."
        case "Housing & Renting":
            return it ? "Affitti: (1) leggi bene il contratto (durata, deposito, spese), (2) documenta lo stato dell'immobile all'ingresso, (3) verifica regole di raccolta differenziata e condominio, (4) segnala al locatore necessità di residenza o richieste specifiche." : "Renting: (1) read the contract carefully (term, deposit, utilities), (2) document the property's condition on check-in, (3) check waste sorting and building rules, (4) inform your landlord if you need residency or specific arrangements."
        case "Open a Bank Account":
            return it ? "Conti correnti: (1) confronta banche/costi (canone, carte, bonifici), (2) prepara passaporto, Codice Fiscale e, se richiesto, prova di indirizzo/permesso, (3) richiedi in filiale o online, (4) attiva app/servizi e conserva IBAN e credenziali in sicurezza." : "Bank accounts: (1) compare banks/fees (account, cards, transfers), (2) prepare passport, Codice Fiscale, and if requested proof of address/permit, (3) open in branch or online, (4) activate app/services and store your IBAN and credentials securely."
        case "Mensa & Kitchens":
            return it ? "Mensa ADISURC: (1) verifica idoneità e fasce prezzo (spesso legate a ISEE/merito), (2) attiva l'accesso con tessera studente/badge, (3) individua le sedi vicino al campus e orari, (4) rispetta le regole di accesso e pagamento." : "ADISURC canteens: (1) check eligibility and price bands (often linked to ISEE/merit), (2) activate access with your student card/badge, (3) find facilities near campus and opening hours, (4) follow access and payment rules."
        case "Apple Developer Academy":
            return it ? "L'Apple Developer Academy (Napoli) offre formazione intensiva su sviluppo e design. Per candidarti: (1) segui il sito ufficiale per bandi e requisiti, (2) prepara portfolio o prove richieste, (3) invia la candidatura nei tempi indicati, (4) in caso di ammissione, segui le indicazioni per accesso al campus e strumenti." : "The Apple Developer Academy (Naples) offers intensive training in development and design. To apply: (1) follow the official site for calls and requirements, (2) prepare your portfolio or required tests, (3) submit your application within the timeline, (4) if admitted, follow campus access and tooling instructions."
        default:
            return nil
        }
    }
}

// Extend ChecklistViewModel to persist checklist completion states to a file.
// - Add helpers: loadProgress(), saveProgress()
// - Save progress when 'items' changes; load on init
// - The persisted file stores [UUID: Bool] for completion

final class ChecklistViewModel: ObservableObject {
    static let shared = ChecklistViewModel()
    private init() {
        loadProgress()
    }

    @Published var items: [ChecklistItem] = [
        ChecklistItem(title: "First Day Essentials", details: "Emergency numbers, key phrases, and local tips to get oriented.", resources: [
            URL(string: "https://112.gov.it")!
        ]),
        ChecklistItem(title: "Codice Fiscale (Tax Code)", details: "Apply at Agenzia delle Entrate. Bring passport and address details.", resources: [
            URL(string: "https://www.agenziaentrate.gov.it")!
        ]),
        ChecklistItem(title: "University Enrollment", details: "Complete enrollment, student card, and international office steps.", resources: [
            URL(string: "https://www.international.unina.it/")!,
            URL(string: "https://studyinitaly.esteri.it/en/home_borse")!
        ]),
        ChecklistItem(title: "Residence Permit", details: "Book appointment, fill the kit, bring photos and required documents.", resources: [
            URL(string: "https://www.poliziadistato.it/articolo/1078")!,
            URL(string: "https://questure.poliziadistato.it/questure/Napoli")!
        ]),
        ChecklistItem(title: "ISEE Certificate", details: "Request ISEE for benefits. Prepare income and residency documents.", resources: [
            URL(string: "https://www.inps.it/it/isee")!,
            URL(string: "https://www.inps.it/it/servizi/servizi-per-tipologia/isee")!
        ]),
        ChecklistItem(title: "Scholarships", details: "Check regional/university calls, requirements, and deadlines.", resources: [
            URL(string: "https://www.adisurcampania.it/")!
        ]),
        ChecklistItem(title: "Transport Pass", details: "Get a UNICO Campania pass for metro/bus with student discounts.", resources: [
            URL(string: "https://www.unicocampania.it/")!
        ]),
        ChecklistItem(title: "Hospitality & Residenza", details: "Register your residenza with the Comune if eligible.", resources: [
            URL(string: "https://www.comune.napoli.it/servizi/ANPR/Residenza")!,
            URL(string: "https://www.asianapoli.it/servizi/raccolta-differenziata/")!
        ]),
        ChecklistItem(title: "Housing & Renting", details: "Review contracts, deposits, and differenziata (waste sorting).", resources: [
            URL(string: "https://www.comune.napoli.it/servizi/ANPR/Residenza")!,
            URL(string: "https://www.asianapoli.it/servizi/raccolta-differenziata/")!
        ]),
        ChecklistItem(title: "Open a Bank Account", details: "Bring ID, Codice Fiscale, and proof of address if required.", resources: [
            URL(string: "https://www.bancaditalia.it/compiti/vigilanza/guida-conto-corrente/index.html")!
        ]),
        ChecklistItem(title: "Mensa & Kitchens", details: "Apply for cafeteria access and link your student card.", resources: [
            URL(string: "https://www.adisurcampania.it/ristorazione/")!
        ]),
        ChecklistItem(title: "Apple Developer Academy", details: "Check application, orientation, and campus access info.", resources: [
            URL(string: "https://www.developeracademy.unina.it/")!
        ])
    ] {
        didSet {
            saveProgress()
        }
    }

    var progress: Double {
        guard !items.isEmpty else { return 0 }
        let completed = items.filter { $0.isCompleted }.count
        return Double(completed) / Double(items.count)
    }

    func toggle(_ item: ChecklistItem) {
        if let index = items.firstIndex(of: item) {
            items[index].isCompleted.toggle()
        }
    }

    // MARK: - Persistence for completion
    private let progressFile = "checklist_progress.json"

    private func documentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    private func progressFileURL() -> URL {
        documentsDirectory().appendingPathComponent(progressFile)
    }
    private func loadProgress() {
        let url = progressFileURL()
        guard let data = try? Data(contentsOf: url),
              let dict = try? JSONDecoder().decode([String: Bool].self, from: data) else { return }
        for (idStr, isComp) in dict {
            if let uuid = UUID(uuidString: idStr), let idx = items.firstIndex(where: { $0.id == uuid }) {
                items[idx].isCompleted = isComp
            }
        }
    }
    private func saveProgress() {
        let dict = Dictionary(uniqueKeysWithValues: items.map { ($0.id.uuidString, $0.isCompleted) })
        if let data = try? JSONEncoder().encode(dict) {
            try? data.write(to: progressFileURL(), options: [.atomic, .completeFileProtection])
        }
    }
}

struct ChecklistView: View {
    @StateObject private var model = ChecklistViewModel.shared
    @ObservedObject private var pinned = PinnedItemsStore.shared
    @AppStorage("appLanguage") private var appLanguage: String = "en"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ProgressView(value: model.progress) {
                        Text(L10n(lang: appLanguage).text("Setup progress", "Avanzamento"))
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal)

                    Text(L10n(lang: appLanguage).text("To‑do items", "Attività"))
                        .font(.footnote.smallCaps())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)

                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(model.items) { item in
                            HStack(alignment: .top, spacing: 12) {
                                Button {
                                    model.toggle(item)
                                } label: {
                                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(item.isCompleted ? .green : .secondary)
                                        .font(.title3)
                                        .accessibilityLabel(item.isCompleted ? L10n(lang: appLanguage).text("Mark as not completed", "Segna come non completato") : L10n(lang: appLanguage).text("Mark as completed", "Segna come completato"))
                                }
                                .buttonStyle(.plain)

                                NavigationLink {
                                    ChecklistDetailView(item: item, toggle: { model.toggle(item) })
                                } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(item.localizedTitle(appLanguage))
                                            .font(.headline)
                                            .lineLimit(1)
                                            .truncationMode(.tail)
                                        Text(item.localizedDetails(appLanguage))
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                            .truncationMode(.tail)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 10)
                            .frame(minHeight: 88)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 0)
                            .background(.thinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                            .contentShape(Rectangle())
                            .contextMenu {
                                Button {
                                    pinned.toggle(item.id)
                                } label: {
                                    Label(pinned.isPinned(item.id) ?
                                        L10n(lang: appLanguage).text("Unpin from Home", "Rimuovi dai preferiti") :
                                        L10n(lang: appLanguage).text("Pin to Home", "Aggiungi ai preferiti"),
                                          systemImage: pinned.isPinned(item.id) ? "pin.slash" : "pin")
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
                .padding(.bottom, 8)
            }
            .background(LinearGradient(colors: [Color(.systemBackground), Color(.secondarySystemBackground)], startPoint: .top, endPoint: .bottom))
        }
    }
}

// ... The rest of the original file remains unchanged ...

#Preview {
    ContentView()
}

// MARK: - Placeholder Views

struct ChecklistDetailView: View {
    let item: ChecklistItem
    let toggle: () -> Void
    var body: some View {
        VStack(spacing: 16) {
            Text(item.localizedTitle("en"))
                .font(.largeTitle)
            Text(item.localizedDetails("en"))
                .foregroundStyle(.secondary)
            Button("Toggle Complete") { toggle() }
        }.padding()
    }
}

struct SettingsView: View {
    var body: some View {
        Text("Settings View Placeholder")
    }
}

struct HistoryView: View {
    var body: some View {
        Text("History View Placeholder")
    }
}

struct ExploreView: View {
    var body: some View {
        Text("Explore View Placeholder")
    }
}

struct DeadlinesView: View {
    var body: some View {
        Text("Deadlines View Placeholder")
    }
}

struct MapServicesView: View {
    var body: some View {
        Text("Map Services View Placeholder")
    }
}
