//
//  HomeView.swift
//  Booked
//
//  Created by Alyssa Wang on 9/23/26.
//

import SwiftUI


// MARK: - Filters

enum FilterGroup: Hashable {
    case library, reservation, noise, spaceType, feature
}

struct ActiveFilter: Hashable {
    let group: FilterGroup
    let value: String
}

struct FilterOption: Hashable {
    let value: String
    let count: Int?
}

struct HomeView: View {
    @Environment(\.openURL) private var openURL
    @State private var viewModel: HomeViewModel

    @State private var showFilters = false
    @State private var selectedLibrary: Library?
    @State private var showSearch = false

    init(
        store: LibraryStore,
        favorites: FavoritesStore = FavoritesStore(),
        filters: FilterStore = FilterStore()
    ) {
        _viewModel = State(initialValue: HomeViewModel(store: store, favorites: favorites, filters: filters))
    }

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    private let tabBarClearance: CGFloat = 76

    // MARK: Body

    var body: some View {
        ZStack {
            Constants.Colors.creamBg.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {

                    logo

                    searchBar

                    chipRow

                    VStack(alignment: .leading, spacing: 16) {
                        sectionHeader
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(viewModel.filtered) { library in
                                LibraryCardView(
                                    library: library,
                                    isFavorite: viewModel.isFavorite(library),
                                    onToggleFavorite: { viewModel.toggleFavorite(library) },
                                    onTap: { selectedLibrary = library }
                                )
                            }
                        }
                        if viewModel.isLoading && viewModel.libraries.isEmpty {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .padding(.top, 40)
                        } else if let error = viewModel.loadError, viewModel.libraries.isEmpty {
                            VStack(spacing: 12) {
                                Text(error)
                                    .font(.subheadline)
                                    .foregroundStyle(Constants.Colors.secondaryText)
                                    .multilineTextAlignment(.center)
                                Button("Try again") {
                                    Task { await viewModel.reload() }
                                }
                                .font(.system(size: 14))
                                .foregroundStyle(Constants.Colors.bookedGreen)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                        } else if viewModel.filtered.isEmpty {
                            Text("No rooms match your search.")
                                .font(.subheadline)
                                .foregroundStyle(Constants.Colors.secondaryText)
                                .frame(maxWidth: .infinity)
                                .padding(.top, 40)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                    .padding(.bottom, tabBarClearance)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .task { await viewModel.load() }
        .sheet(isPresented: $showFilters) {
            FilterSheetView(filters: viewModel.filters, libraries: viewModel.libraries)
        }

        .fullScreenCover(item: $selectedLibrary) { library in
            LibraryDetailView(
                library: library,
                isFavorite: viewModel.isFavorite(library),
                onToggleFavorite: { viewModel.toggleFavorite(library) },
                onBack: { selectedLibrary = nil },
                onBook: { if let url = library.bookingURL { openURL(url) } }
            )
        }
    }

    private var logo: some View {
        Image("booked_logo_green")
            .resizable()
            .frame(width: 28.2, height: 28.2)
            .padding(.top, 8)
            .padding(.bottom, 16)
    }

    private var searchBar: some View {
        HStack(spacing: 12) {
            Button { showSearch = true } label: {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 18))
                        .foregroundStyle(Constants.Colors.secondaryText)
                    Text(viewModel.searchText.isEmpty ? "Where to book?" : viewModel.searchText)
                        .font(.system(size: 18))
                        .foregroundStyle(viewModel.searchText.isEmpty
                                         ? Constants.Colors.tertiaryText
                                         : Constants.Colors.primaryText)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .frame(height: 52)
                .background(Constants.Colors.creamBg, in: Capsule())
                .overlay(Capsule().stroke(Constants.Colors.cardBorder, lineWidth: 1.5))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Search")
            .accessibilityHint("Opens search")

            Button { showFilters = true } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 20))
                    .foregroundStyle(Constants.Colors.bookedGreen)
                    .frame(width: 32, height: 44)
                    .overlay(alignment: .topTrailing) {
                        if viewModel.filters.activeCount > 0 {
                            Text("\(viewModel.filters.activeCount)")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 16, height: 16)
                                .background(Constants.Colors.bookedGreen, in: Circle())
                                .offset(x: 4, y: 0)
                        }
                    }
            }
            .accessibilityLabel("Filters")
        }
        .padding(.horizontal, 20)
        .fullScreenCover(isPresented: $showSearch) {
            SearchView(
                initialQuery: viewModel.searchText,
                libraries: viewModel.libraries,
                onSearch: { term in
                    viewModel.searchText = term
                    showSearch = false
                },
                onClose: { showSearch = false }
            )
        }
    }

    private var chipRow: some View {
        FilterChipRow(filters: viewModel.filters)
    }

    private var sectionHeader: some View {
        HStack {
            Text(viewModel.hasActiveFilters ? "\(viewModel.filtered.count) rooms" : "Available now")
                .font(.system(size: 22))
                .foregroundStyle(Constants.Colors.primaryText)
            Spacer()
            if viewModel.hasActiveFilters {
                Button("Clear all") { viewModel.clearAll() }
                    .font(.system(size: 14))
                    .foregroundStyle(Constants.Colors.secondaryText)
            }
        }
    }
}


#Preview {
    HomeView(store: LibraryStore(libraries: Library.sampleData))
}
