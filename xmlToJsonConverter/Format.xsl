<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
    <!--
        Converts a PSF config.xml into the config.json that PSF reads.
        Element values are copied into the JSON as-is, so backslashes in paths and regex patterns
        must already be JSON-escaped in the XML (for example <pattern>.*\\.txt</pattern>).
        Run Test-XmlToJson.ps1 after changing this file.
    -->
    <xsl:template match="configuration">
{
    "applications" : [
    <xsl:for-each select="applications/application">
        {
            "id": "<xsl:value-of select="id"/>",
            "executable": "<xsl:value-of select="executable"/>"
            <xsl:if test="arguments">
            , "arguments": "<xsl:value-of select="arguments"/>"
            </xsl:if>
            <xsl:if test="workingDirectory">
            , "workingDirectory": "<xsl:value-of select="workingDirectory"/>"
            </xsl:if>
            <xsl:call-template name="boolProperty">
                <xsl:with-param name="name">inPackageContext</xsl:with-param>
                <xsl:with-param name="node" select="inPackageContext"/>
            </xsl:call-template>
            <xsl:call-template name="boolProperty">
                <xsl:with-param name="name">waitForDebugger</xsl:with-param>
                <xsl:with-param name="node" select="waitForDebugger"/>
            </xsl:call-template>
            <xsl:call-template name="boolProperty">
                <xsl:with-param name="name">stopOnScriptError</xsl:with-param>
                <xsl:with-param name="node" select="stopOnScriptError"/>
            </xsl:call-template>
            <xsl:if test="scriptExecutionMode">
            , "scriptExecutionMode": "<xsl:value-of select="scriptExecutionMode"/>"
            </xsl:if>
            <xsl:if test="monitor">
            , "monitor" :
            {
                "executable": "<xsl:value-of select="monitor/executable"/>"
                , "arguments": "<xsl:value-of select="monitor/arguments"/>"
                <xsl:call-template name="boolProperty">
                    <xsl:with-param name="name">asadmin</xsl:with-param>
                    <xsl:with-param name="node" select="monitor/asadmin"/>
                </xsl:call-template>
                <xsl:call-template name="boolProperty">
                    <xsl:with-param name="name">wait</xsl:with-param>
                    <xsl:with-param name="node" select="monitor/wait"/>
                </xsl:call-template>
            }
            </xsl:if>
            <xsl:if test="startScript">
            , "startScript":
                <xsl:call-template name="script">
                    <xsl:with-param name="script" select="startScript"/>
                </xsl:call-template>
            </xsl:if>
            <xsl:if test="endScript">
            , "endScript":
                <xsl:call-template name="script">
                    <xsl:with-param name="script" select="endScript"/>
                </xsl:call-template>
            </xsl:if>
        }
        <xsl:if test="position()!=last()">
        ,
        </xsl:if>
    </xsl:for-each>
    ]
    <xsl:if test="processes">
    , "processes" : [
    <xsl:for-each select="processes/process">
        {
            "executable": "<xsl:value-of select="executable"/>"
            <xsl:if test="fixups/fixup">
            ,"fixups": [
                <xsl:for-each select="fixups/fixup">
                {
                    <!-- Windows file names are case-insensitive, so match the dll name in lower case. -->
                    <xsl:variable name="dllName" select="translate(dll, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz')" />
                    "dll": "<xsl:value-of select="dll"/>"
                    <!-- Each fixup's config is converted by its own block below. Stop on config for any other fixup
                         rather than leaving it out of config.json without a warning. -->
                    <xsl:if test="(config/* or normalize-space(config) != '')
                                  and not(contains($dllName, 'waitfordebuggerfixup') or contains($dllName, 'tracefixup')
                                          or contains($dllName, 'fileredirection') or contains($dllName, 'reglegacyfixups')
                                          or contains($dllName, 'dynamiclibraryfixup') or contains($dllName, 'envvarfixup'))">
                        <xsl:message terminate="yes"><xsl:value-of select="dll"/>: Format.xsl doesn't know this fixup, so it can't convert its config. Write config.json by hand, or add a block for the fixup to Format.xsl.</xsl:message>
                    </xsl:if>
                    <xsl:if test="contains($dllName, 'waitfordebuggerfixup') and normalize-space(config/enabled) != ''">
                        , "config" :
                        {
                            <xsl:call-template name="boolProperty">
                                <xsl:with-param name="name">enabled</xsl:with-param>
                                <xsl:with-param name="node" select="config/enabled"/>
                                <xsl:with-param name="comma" select="false()"/>
                            </xsl:call-template>
                        }
                    </xsl:if>
                    <xsl:if test="contains($dllName, 'tracefixup')">
                        ,"config":
                        {
                            <xsl:if test="config/traceMethod">
                                "traceMethod": "<xsl:value-of select="config/traceMethod"/>"
                            </xsl:if>

                            <xsl:if test="config/traceLevels" >
                                <xsl:if test="config/traceMethod">
                                ,
                                </xsl:if>
                                "traceLevels":
                                {
                                    <xsl:choose>
                                        <xsl:when test="config/traceLevels/traceLevel/@level='default'">
                                            "default": "<xsl:value-of select="config/traceLevels/traceLevel"/>"
                                        </xsl:when>
                                        <xsl:otherwise>
                                            <xsl:for-each select="config/traceLevels/traceLevel">
                                                "<xsl:value-of select="@level"/>": "<xsl:value-of select="current()"/>"
                                                <xsl:if test="position()!=last()">
                                                    ,
                                                </xsl:if>
                                            </xsl:for-each>
                                        </xsl:otherwise>
                                    </xsl:choose>
                                }
                            </xsl:if>

                            <xsl:if test="config/breakOn">
                                , "breakOn":
                                {
                                    <xsl:choose>
                                        <xsl:when test="config/breakOn/break/@level='default'">
                                            "default": "<xsl:value-of select="config/breakOn/break"/>"
                                        </xsl:when>
                                        <xsl:otherwise>
                                            <xsl:for-each select="config/breakOn/break">
                                                "<xsl:value-of select="@level"/>": "<xsl:value-of select="current()"/>"
                                                <xsl:if test="position()!=last()">
                                                    ,
                                                </xsl:if>
                                            </xsl:for-each>
                                        </xsl:otherwise>
                                    </xsl:choose>
                                }
                            </xsl:if>

                            <xsl:call-template name="boolProperty">
                                <xsl:with-param name="name">waitForDebugger</xsl:with-param>
                                <xsl:with-param name="node" select="config/waitForDebugger"/>
                            </xsl:call-template>

                            <xsl:call-template name="boolProperty">
                                <xsl:with-param name="name">traceFunctionEntry</xsl:with-param>
                                <xsl:with-param name="node" select="config/traceFunctionEntry"/>
                            </xsl:call-template>

                            <xsl:call-template name="boolProperty">
                                <xsl:with-param name="name">traceCallingModule</xsl:with-param>
                                <xsl:with-param name="node" select="config/traceCallingModule"/>
                            </xsl:call-template>

                            <xsl:call-template name="boolProperty">
                                <xsl:with-param name="name">ignoreDllLoad</xsl:with-param>
                                <xsl:with-param name="node" select="config/ignoreDllLoad"/>
                            </xsl:call-template>
                        }
                    </xsl:if>
                    <xsl:if test="contains($dllName, 'fileredirection')">
                        <xsl:variable name="redirectedPaths" select="config/redirectedPaths" />
                        ,"config":
                        {
                            "redirectedPaths": {
                                <xsl:if test="$redirectedPaths/packageRelative">
                                    "packageRelative": [
                                    <xsl:for-each select="$redirectedPaths/packageRelative/pathConfig">
                                        <xsl:call-template name="pathConfig"/>
                                        <xsl:if test="position()!=last()">
                                            ,
                                        </xsl:if>
                                    </xsl:for-each>
                                    ]
                                </xsl:if>
                                <xsl:if test="$redirectedPaths/packageDriveRelative">
                                    <xsl:if test="$redirectedPaths/packageRelative">
                                    ,
                                    </xsl:if>
                                    "packageDriveRelative": [
                                    <xsl:for-each select="$redirectedPaths/packageDriveRelative/pathConfig">
                                        <xsl:call-template name="pathConfig"/>
                                        <xsl:if test="position()!=last()">
                                            ,
                                        </xsl:if>
                                    </xsl:for-each>
                                    ]
                                </xsl:if>
                                <xsl:if test="$redirectedPaths/knownFolders">
                                    <xsl:if test="$redirectedPaths/packageRelative or $redirectedPaths/packageDriveRelative">
                                    ,
                                    </xsl:if>
                                    "knownFolders": [
                                    <xsl:for-each select="$redirectedPaths/knownFolders/knownFolder">
                                        {
                                            "id": "<xsl:value-of select="id"/>",
                                            "relativePaths": [
                                            <xsl:for-each select="relativePaths/relativePath">
                                                <xsl:call-template name="pathConfig"/>
                                                <xsl:if test="position()!=last()">
                                                    ,
                                                </xsl:if>
                                            </xsl:for-each>
                                            ]
                                        }
                                        <xsl:if test="position()!=last()">
                                            ,
                                        </xsl:if>
                                    </xsl:for-each>
                                    ]
                                </xsl:if>
                            }
                        }
                    </xsl:if>
                    <xsl:if test="contains($dllName, 'reglegacyfixups')">
                        ,"config": [
                        <xsl:for-each select="config/remediations">
                            {
                                "remediation": [
                                <xsl:for-each select="remediation">
                                    {
                                        "type": "<xsl:value-of select="type"/>"
                                        <xsl:if test="hive">
                                            , "hive": "<xsl:value-of select="hive"/>"
                                        </xsl:if>
                                        <xsl:if test="patterns">
                                            , "patterns":
                                            <xsl:call-template name="stringArray">
                                                <xsl:with-param name="items" select="patterns/pattern"/>
                                            </xsl:call-template>
                                        </xsl:if>
                                        <xsl:if test="access">
                                            , "access": "<xsl:value-of select="access"/>"
                                        </xsl:if>
                                        <xsl:if test="key">
                                            , "key": "<xsl:value-of select="key"/>"
                                        </xsl:if>
                                        <xsl:if test="values">
                                            , "values":
                                            <xsl:call-template name="stringArray">
                                                <xsl:with-param name="items" select="values/value"/>
                                            </xsl:call-template>
                                        </xsl:if>
                                        <xsl:if test="dependency">
                                            , "dependency": "<xsl:value-of select="dependency"/>"
                                        </xsl:if>
                                        <xsl:if test="data">
                                            , "data": [
                                            <xsl:for-each select="data">
                                                {
                                                    "key": "<xsl:value-of select="key"/>",
                                                    "values": {
                                                    <!-- <value name="Install Path">data</value> allows registry value names that
                                                         aren't valid element names; <version>data</version> is the short form. -->
                                                    <xsl:for-each select="values/*">
                                                        <xsl:choose>
                                                            <xsl:when test="self::value and @name">
                                                                "<xsl:value-of select="@name"/>": "<xsl:value-of select="current()"/>"
                                                            </xsl:when>
                                                            <xsl:otherwise>
                                                                "<xsl:value-of select="local-name()"/>": "<xsl:value-of select="current()"/>"
                                                            </xsl:otherwise>
                                                        </xsl:choose>
                                                        <xsl:if test="position()!=last()">
                                                            ,
                                                        </xsl:if>
                                                    </xsl:for-each>
                                                    }
                                                }
                                                <xsl:if test="position()!=last()">
                                                    ,
                                                </xsl:if>
                                            </xsl:for-each>
                                            ]
                                        </xsl:if>
                                    }
                                    <xsl:if test="position()!=last()">
                                        ,
                                    </xsl:if>
                                </xsl:for-each>
                                ]
                            }
                            <xsl:if test="position()!=last()">
                                ,
                            </xsl:if>
                        </xsl:for-each>
                        ]
                    </xsl:if>
                    <xsl:if test="contains($dllName, 'dynamiclibraryfixup')">
                        ,"config":
                        {
                            <xsl:call-template name="boolProperty">
                                <xsl:with-param name="name">forcePackageDllUse</xsl:with-param>
                                <xsl:with-param name="node" select="config/forcePackageDllUse"/>
                                <xsl:with-param name="comma" select="false()"/>
                            </xsl:call-template>
                            <xsl:if test="config/relativeDllPaths">
                                <xsl:if test="normalize-space(config/forcePackageDllUse) != ''">
                                ,
                                </xsl:if>
                                "relativeDllPaths": [
                                <xsl:for-each select="config/relativeDllPaths/relativeDllPath">
                                    {
                                        "name": "<xsl:value-of select="name"/>",
                                        "filepath": "<xsl:value-of select="filepath"/>"
                                    }
                                    <xsl:if test="position()!=last()">
                                        ,
                                    </xsl:if>
                                </xsl:for-each>
                                ]
                            </xsl:if>
                        }
                    </xsl:if>
                    <xsl:if test="contains($dllName, 'envvarfixup')">
                        ,"config":
                        {
                            "envVars": [
                            <xsl:for-each select="config/envVars/envVar">
                                {
                                    "name": "<xsl:value-of select="name"/>",
                                    "value": "<xsl:value-of select="value"/>"
                                    <xsl:if test="useregistry">
                                        , "useregistry": "<xsl:value-of select="useregistry"/>"
                                    </xsl:if>
                                    <xsl:if test="dependency">
                                        , "dependency": "<xsl:value-of select="dependency"/>"
                                    </xsl:if>
                                }
                                <xsl:if test="position()!=last()">
                                    ,
                                </xsl:if>
                            </xsl:for-each>
                            ]
                        }
                    </xsl:if>
                }
                    <xsl:if test="position()!=last()">
                        ,
                    </xsl:if>
                </xsl:for-each>
                ]
            </xsl:if>
        }
        <xsl:if test="position()!=last()">
            ,
        </xsl:if>
    </xsl:for-each>
    ]
    </xsl:if>
    <xsl:call-template name="boolProperty">
        <xsl:with-param name="name">enableReportError</xsl:with-param>
        <xsl:with-param name="node" select="enableReportError"/>
    </xsl:call-template>
}
    </xsl:template>

    <!-- A startScript or endScript object. -->
    <xsl:template name="script">
        <xsl:param name="script"/>
                {
                    "scriptPath": "<xsl:value-of select="$script/scriptPath"/>"
                    <xsl:if test="$script/scriptArguments">
                    , "scriptArguments": "<xsl:value-of select="$script/scriptArguments"/>"
                    </xsl:if>
                    <xsl:call-template name="boolProperty">
                        <xsl:with-param name="name">runInVirtualEnvironment</xsl:with-param>
                        <xsl:with-param name="node" select="$script/runInVirtualEnvironment"/>
                    </xsl:call-template>
                    <xsl:call-template name="boolProperty">
                        <xsl:with-param name="name">runOnce</xsl:with-param>
                        <xsl:with-param name="node" select="$script/runOnce"/>
                    </xsl:call-template>
                    <xsl:call-template name="boolProperty">
                        <xsl:with-param name="name">showWindow</xsl:with-param>
                        <xsl:with-param name="node" select="$script/showWindow"/>
                    </xsl:call-template>
                    <xsl:call-template name="boolProperty">
                        <xsl:with-param name="name">waitForScriptToFinish</xsl:with-param>
                        <xsl:with-param name="node" select="$script/waitForScriptToFinish"/>
                    </xsl:call-template>
                    <xsl:if test="normalize-space($script/timeout) != ''">
                        <xsl:if test="translate(normalize-space($script/timeout), '0123456789', '') != ''">
                            <xsl:message terminate="yes">timeout must be a whole number of seconds, not '<xsl:value-of select="$script/timeout"/>'.</xsl:message>
                        </xsl:if>
                    , "timeout": <xsl:value-of select="normalize-space($script/timeout)"/>
                    </xsl:if>
                }
    </xsl:template>

    <!--
        Writes , "name": true or false for a boolean element. Accepts true/false in any case and 1/0, which some readmes use.
        Writes nothing when the element is missing or empty, and stops the conversion on any other value
        rather than producing a config.json that PSF can't read.
    -->
    <xsl:template name="boolProperty">
        <xsl:param name="name"/>
        <xsl:param name="node"/>
        <xsl:param name="comma" select="true()"/>
        <xsl:variable name="value" select="translate(normalize-space($node), 'TRUEFALS', 'truefals')"/>
        <xsl:if test="$value != ''">
            <xsl:if test="$comma">, </xsl:if>
            <xsl:text>"</xsl:text>
            <xsl:value-of select="$name"/>
            <xsl:text>": </xsl:text>
            <xsl:choose>
                <xsl:when test="$value = 'true' or $value = '1'">true</xsl:when>
                <xsl:when test="$value = 'false' or $value = '0'">false</xsl:when>
                <xsl:otherwise>
                    <xsl:message terminate="yes"><xsl:value-of select="$name"/> must be true or false, not '<xsl:value-of select="$node"/>'.</xsl:message>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:if>
    </xsl:template>

    <!-- A FileRedirectionFixup base/patterns object: a pathConfig or a knownFolder relativePath. -->
    <xsl:template name="pathConfig">
                                        {
                                            "base": "<xsl:value-of select="base"/>",
                                            "patterns":
                                            <xsl:call-template name="stringArray">
                                                <xsl:with-param name="items" select="patterns/pattern"/>
                                            </xsl:call-template>
                                            <!-- The FileRedirectionFixup readme's XML example used to spell these
                                                 redirectedTargetBase, IsExclusion and IsReadOnly. -->
                                            <xsl:if test="redirectTargetBase|redirectedTargetBase">
                                            , "redirectTargetBase": "<xsl:value-of select="redirectTargetBase|redirectedTargetBase"/>"
                                            </xsl:if>
                                            <xsl:call-template name="boolProperty">
                                                <xsl:with-param name="name">isExclusion</xsl:with-param>
                                                <xsl:with-param name="node" select="isExclusion|IsExclusion"/>
                                            </xsl:call-template>
                                            <xsl:call-template name="boolProperty">
                                                <xsl:with-param name="name">isReadOnly</xsl:with-param>
                                                <xsl:with-param name="node" select="isReadOnly|IsReadOnly"/>
                                            </xsl:call-template>
                                        }
    </xsl:template>

    <xsl:template name="stringArray">
        <xsl:param name="items"/>
        [
        <xsl:for-each select="$items">
            "<xsl:value-of select="current()"/>"
            <xsl:if test="position()!=last()">
                ,
            </xsl:if>
        </xsl:for-each>
        ]
    </xsl:template>
    <xsl:output omit-xml-declaration="yes"/>
</xsl:stylesheet>
