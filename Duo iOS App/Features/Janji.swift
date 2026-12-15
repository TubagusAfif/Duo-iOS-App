import SwiftUI

struct Appointments: View {
    @Environment(Store.self) var s
    @State private var past = false
    var body: some View {
        Deck {
            ProfileButton()
            if s.linked {
                if s.success {
                    VStack(alignment: .leading) {
                        Label("Permintaan dikirim", systemImage: "checkmark.circle.fill").bold()
                        Text("Klinik akan mengonfirmasi jadwal Anda.")
                        Button("Tutup") { s.success = false }.frame(minHeight: 44)
                    }.panel()
                }
                Picker("Janji", selection: $past) {
                    Text("Mendatang").tag(false)
                    Text("Sebelumnya").tag(true)
                }.pickerStyle(.segmented)
                let rows = past ? s.own.filter { !s.open($0) } : s.upcoming
                if rows.isEmpty {
                    EmptyState(
                        title: past ? "Belum ada janji sebelumnya" : "Belum ada janji mendatang",
                        icon: "calendar")
                }
                ForEach(rows) { r in
                    NavigationLink(value: Page.appointment(r.id)) {
                        VStack(alignment: .leading, spacing: 12) {
                            DentistHeader(id: r.slot.doctorID, clinic: r.slot.clinicID)
                            Divider()
                            Label(
                                localDate(r.slot.startsAt, "EEE, d MMM yyyy · HH.mm") + " WIB",
                                systemImage: "calendar")
                            Status(value: r.status(at: s.now).label)
                        }.panel()
                    }.buttonStyle(ClinicPress())
                }
                BookButton()
            } else {
                Gate()
            }
        }.navigationTitle("Janji").onChange(of: s.success) { if s.success { past = false } }
    }
}
struct Booking: View {
    @Environment(Store.self) var s
    @State var step = 1
    @State private var clinic = PortalDemo.kemang.id
    @State private var clinician: UUID?
    @State private var date = PortalDemo.now
    @State private var slot: Date?
    @State private var note = ""
    @State private var conflict: Date?
    @State private var sent = false
    init(clinic: UUID = PortalDemo.kemang.id, review: Bool = false) {
        _clinic = State(initialValue: clinic)
        if review, let choice = PortalDemo.kemangAvailableSlots.first {
            _step = State(initialValue: 3)
            _clinician = State(initialValue: choice.doctorID)
            _slot = State(initialValue: choice.startsAt)
        }
    }
    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = jakarta
        return c
    }
    @State private var requestID = UUID()
    var available: [Date] { s.slots(clinic: clinic, day: date).filter { $0 != conflict } }
    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Label(s.profile?.name ?? "", systemImage: "person.crop.circle").font(.headline)
                    ProgressView(value: Double(step), total: 3)
                        .accessibilityLabel("Langkah pemesanan")
                        .accessibilityValue("\(step) dari 3")
                }
            } header: {
                Text("Pasien · Langkah \(step) dari 3")
            }
            if !s.loyalty {
                Text("Belum ada cabang yang menerima permintaan janji.")
            } else if s.upcoming.count >= 3 {
                Text("Batas tiga janji aktif tercapai.")
            } else if step == 1 {
                Picker("Cabang", selection: $clinic) {
                    ForEach([PortalDemo.kemang, PortalDemo.bintaro]) { Text($0.name).tag($0.id) }
                }
                let candidate = clinic == PortalDemo.kemang.id ? PortalDemo.sari : PortalDemo.maya
                Button {
                    clinician = candidate.id
                } label: {
                    HStack {
                        DentistHeader(id: candidate.id, clinic: clinic)
                        Image(systemName: clinician == candidate.id ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(Color("Lagoon"))
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(clinician == candidate.id ? .isSelected : [])
                Button("Lanjut") { step = 2 }.disabled(clinician == nil)
            } else if step == 2 {
                if let clinician { DentistHeader(id: clinician, clinic: clinic) }
                DateStrip(start: s.now, calendar: calendar, selection: $date)
                DatePicker(
                    "Tanggal", selection: $date,
                    in: calendar.startOfDay(for: s.now)...s.now.addingTimeInterval(30 * 86400),
                    displayedComponents: .date)
                if let conflict, calendar.isDate(conflict, inSameDayAs: date) {
                    Text("Jadwal tidak tersedia. Pilih waktu lain.")
                }
                if available.isEmpty {
                    Text(calendar.isDateInWeekend(date) ? "Klinik tutup" : "Tidak ada jadwal tersedia")
                }
                if !available.isEmpty {
                    Section("Waktu tersedia") {
                        SlotChoices(times: available, selection: $slot)
                    }
                }
                TextField("Keluhan (opsional)", text: $note, axis: .vertical)
                Button("Lanjut") { step = 3 }.disabled(slot == nil)
            } else if let clinician, let slot {
                LabeledContent("Klinik", value: branch(clinic))
                LabeledContent("Dokter", value: doctor(clinician))
                Text(localDate(slot, "EEEE, d MMM yyyy · HH.mm") + " WIB")
                if !note.isEmpty { LabeledContent("Keluhan", value: note) }
                Text("Klinik akan mengonfirmasi jadwal Anda.").foregroundStyle(.secondary)
            }
        }.navigationBarTitleDisplayMode(.inline).navigationTitle(
            ["Pilih klinik dan dokter", "Pilih jadwal", "Tinjau permintaan"][step - 1]
        )
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Tutup") { s.sheet = nil } }
            if step > 1 { ToolbarItem(placement: .primaryAction) { Button("Kembali") { step -= 1 } } }
        }
        .safeAreaInset(edge: .bottom) {
            if step == 3 { send.buttonStyle(ClinicPress()).background(.regularMaterial) }
        }
        .onChange(of: clinic) {
            clinician = nil
            slot = nil
            conflict = nil
        }.onChange(of: clinician) { slot = nil }.onChange(of: date) { slot = nil }
    }
    var send: some View {
        Button {
            guard !sent, s.linked, s.upcoming.count < 3, let t = slot, available.contains(t), let clinician
            else { return }
            guard
                s.submit(
                    id: requestID, slot: .init(clinicID: clinic, doctorID: clinician, startsAt: t), note: note
                )
            else {
                conflict = t
                slot = nil
                step = 2
                return
            }
            sent = true
            s.tab = 1
            s.sheet = nil
        } label: {
            Text("Kirim permintaan").primaryAction()
        }.padding()
    }
}

#Preview("Tinjau permintaan") { NavigationStack { Booking(review: true) }.environment(Store()) }

private struct SlotChoices: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let times: [Date]
    @Binding var selection: Date?

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 220 : 118))],
            alignment: .leading
        ) {
            ForEach(times, id: \.self) { time in
                let selected = selection == time
                Button {
                    selection = time
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        Text(localDate(time, "HH.mm") + " WIB").monospacedDigit()
                    }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(
                        selected ? Color(red: 0.03, green: 0.23, blue: 0.29) : Color("Canvas"),
                        in: .rect(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: selection)
    }
}

struct DentistHeader: View {
    let id: UUID
    let clinic: UUID

    var body: some View {
        AdaptiveRow {
            Image(id == PortalDemo.sari.id ? "SariPortrait" : "MayaPortrait")
                .resizable().scaledToFill()
                .frame(width: 84, height: 98)
                .clipShape(.rect(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(doctor(id)).font(ClinicStyle.heading)
                Text("Dokter gigi umum").font(.subheadline).foregroundStyle(.secondary)
                Label(branch(clinic), systemImage: "mappin").font(.caption.bold())
                    .foregroundStyle(ClinicStyle.accent)
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct DateStrip: View {
    let start: Date
    let calendar: Calendar
    @Binding var selection: Date
    private var days: [Date] {
        (0...30).compactMap { calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: start)) }
    }
    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(days, id: \.self) { day in
                        let active = calendar.isDate(day, inSameDayAs: selection)
                        Button {
                            selection = day
                        } label: {
                            VStack(spacing: 5) {
                                Text(localDate(day, "EEE")).font(.caption)
                                Text(localDate(day, "dd")).font(.title3.bold())
                            }
                            .padding(9).frame(minWidth: 48)
                            .foregroundStyle(active ? Color.white : Color.primary)
                            .background(
                                active ? Color(red: 0.03, green: 0.23, blue: 0.29) : Color("Canvas"),
                                in: .rect(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(localDate(day, "EEEE, d MMMM yyyy"))
                        .accessibilityAddTraits(active ? .isSelected : [])
                    }
                }
            }
            .scrollIndicators(.hidden)
            .onChange(of: selection, initial: true) {
                reader.scrollTo(calendar.startOfDay(for: selection), anchor: .center)
            }
        }
    }
}
