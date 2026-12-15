Name:           pumkin-raid
Version:        %{?_version}%{!?_version:0.0.6}
Release:        1%{?dist}
Summary:        Fast-paced deterministic arcade slicing game powered by Swift and SDL2
License:        Apache-2.0 OR MIT
URL:            https://github.com/sebastienrousseau/PumkinRaidApp
Requires:       SDL2

%description
Native Linux build of PumkinRaid sharing the deterministic GameEngineLib
simulation with Apple and Web releases.

%install
rm -rf %{buildroot}
install -Dm755 %{_binary_path} %{buildroot}%{_bindir}/pumkin-raid
install -Dm644 %{_desktop_path} %{buildroot}%{_datadir}/applications/pumkin-raid.desktop
install -Dm644 %{_icon_path} %{buildroot}%{_datadir}/icons/hicolor/256x256/apps/pumkin-raid.png

%files
%{_bindir}/pumkin-raid
%{_datadir}/applications/pumkin-raid.desktop
%{_datadir}/icons/hicolor/256x256/apps/pumkin-raid.png

%changelog
* Tue Dec 15 2026 Sebastien Rousseau <sebastienrousseau@users.noreply.github.com> - 0.0.6-1
- Initial native Linux SDL2 package release.
