#include "common.hpp"

#include <qstandardpaths.h>
#include <qtenvironmentvariables.h>

namespace shayar::shell::config {

using Qt::StringLiterals::operator""_s;

Q_LOGGING_CATEGORY(lcConfig, "shayar.config", QtInfoMsg)

QString configDir() {
    const QString profile = qEnvironmentVariable("SHAYAR_PROFILE");
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + u"/"_s +
           (profile.isEmpty() ? u"shayar"_s : profile);
}

QString monitorConfigDir() {
    return configDir() + u"/monitors"_s;
}

} // namespace shayar::shell::config
