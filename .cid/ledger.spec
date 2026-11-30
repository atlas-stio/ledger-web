%{!?_version:  %define _version 0.0.1}
%{!?_release:  %define _release 1}
%{!?_packager: %define _packager Your Name}
%{!?_email:    %define _email    your.email@company.com}

Name:           ledger
Version:        %{_version}
Release:        %{_release}%{?dist}
Summary:        ledger Web Application

License:        MIT
URL:            https://github.com/atlas-stio/ledger-web
Source0:        %{name}-%{version}.tar.gz

%global _enable_debug_packages 0
%global debug_package %{nil}

BuildArch:      x86_64
Requires:       bash >= 4.0
Requires(post): /bin/sh
Requires(postun): /bin/sh

%description
ledger is a web application that provides web UI services.

%prep
%setup -q

%build
:

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}/opt/www/ledger
cp -a ./* %{buildroot}/opt/www/ledger/

%files
/opt/www/ledger

%post
if id nginx >/dev/null 2>&1 && getent group nginx >/dev/null 2>&1; then
    printf "Detected nginx user/group, setting ownership of /opt/www/ledger...\n"
    chown -R nginx:nginx /opt/www/ledger
else
    cat << EOF
=====================================================================
WARNING: nginx user/group does not exist on this system.

Please create the nginx user and group using:
  # useradd -r -s /sbin/nologin nginx

Then set proper ownership:
  # chown -R nginx:nginx /opt/www/ledger

Failure to set ownership may cause web service permission issues.
=====================================================================
EOF
fi

%clean
rm -rf %{buildroot}

%postun
if [ $1 -eq 0 ]; then
    rm -rf /opt/www/ledger
    rmdir /opt/www >/dev/null 2>&1 || :
fi

%changelog
* %(date +"%a %b %d %Y") %{version}-%{release}
- Initial build of ledger web application
