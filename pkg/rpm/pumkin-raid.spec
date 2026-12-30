Name:           pumkin-raid
Version:        %{_version}
Release:        1%{?dist}
Summary:        Fast-paced deterministic arcade slicing game powered by Swift and SDL2
License:        Apache-2.0 OR MIT
URL:            https://github.com/sebastienrousseau/PumkinRaidApp
Requires:       SDL2, SDL2_image, SDL2_ttf, SDL2_mixer

%description
Native Linux build of PumkinRaid sharing the deterministic SwiftCoreGames
simulation with Apple and Web releases.

%install
rm -rf %{buildroot}
install -Dm755 %{_binary_path} %{buildroot}%{_bindir}/pumkin-raid
install -Dm644 %{_desktop_path} %{buildroot}%{_datadir}/applications/pumkin-raid.desktop
install -Dm644 %{_icon_path} %{buildroot}%{_datadir}/icons/hicolor/256x256/apps/pumkin-raid.png
install -Dm644 %{_man_path} %{buildroot}%{_mandir}/man6/pumkin-raid.6
install -Dm644 %{_completion_path} %{buildroot}%{_datadir}/bash-completion/completions/pumkin-raid
install -d %{buildroot}%{_datadir}/pumkin-raid/Resources
cp -a %{_resources_path}/Images %{buildroot}%{_datadir}/pumkin-raid/Resources/
cp -a %{_resources_path}/Audio %{buildroot}%{_datadir}/pumkin-raid/Resources/
cp -a %{_resources_path}/Fonts %{buildroot}%{_datadir}/pumkin-raid/Resources/

%files
%{_bindir}/pumkin-raid
%{_datadir}/applications/pumkin-raid.desktop
%{_datadir}/icons/hicolor/256x256/apps/pumkin-raid.png
%{_datadir}/pumkin-raid/Resources
%{_mandir}/man6/pumkin-raid.6*
%{_datadir}/bash-completion/completions/pumkin-raid
