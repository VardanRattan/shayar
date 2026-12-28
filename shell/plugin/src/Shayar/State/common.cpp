#include "common.hpp"

#include <qstandardpaths.h>
#include <qtenvironmentvariables.h>

namespace shayar::shell::state {

using Qt::StringLiterals::operator""_s;

Q_LOGGING_CATEGORY(lcState, "shayar.state", QtInfoMsg)

QString stateDir() {
    const QString profile = qEnvironmentVariable("SHAYAR_PROFILE");
    return QStandardPaths::writableLocation(QStandardPaths::GenericStateLocation) + u"/"_s +
           (profile.isEmpty() ? u"shayar"_s : profile);
}

QString monitorStateDir() {
    return stateDir() + u"/monitors"_s;
}

QString runtimeDir() {
    const QString profile = qEnvironmentVariable("SHAYAR_PROFILE");
    return QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation) + u"/"_s +
           (profile.isEmpty() ? u"shayar"_s : profile);
}

QString monitorRuntimeDir() {
    return runtimeDir() + u"/monitors"_s;
}

} // namespace shayar::shell::state
