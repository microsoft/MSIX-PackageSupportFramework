<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
    <!--
        Converts a PSF config.xml into the config.json that PSF reads.
        Element values are copied into the JSON as-is, so backslashes in paths and regex patterns
        must already be JSON-escaped in the XML (for example <pattern>.*\\.txt</pattern>).
        Run Test-XmlToJson.ps1 after changing this file.
    -->
    <xsl:template match="configuration">
    <!-- Check the elements on the way to each fixup, so a misspelled <processes>, <process>, <fixups> or <fixup>
         isn't skipped together with everything under it. -->
    <xsl:call-template name="checkElements">
        <xsl:with-param name="parent" select="."/>
        <xsl:with-param name="allowed"> applications processes enableReportError </xsl:with-param>
    </xsl:call-template>
    <xsl:call-template name="checkElements">
        <xsl:with-param name="parent" select="processes"/>
        <xsl:with-param name="allowed"> process* </xsl:with-param>
    </xsl:call-template>
    <xsl:call-template name="checkElements">
        <xsl:with-param name="parent" select="processes/process"/>
        <xsl:with-param name="allowed"> executable fixups </xsl:with-param>
    </xsl:call-template>
    <xsl:call-template name="checkElements">
        <xsl:with-param name="parent" select="processes/process/fixups"/>
        <xsl:with-param name="allowed"> fixup* </xsl:with-param>
    </xsl:call-template>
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
                    <xsl:if test="normalize-space(dll) = ''">
                        <xsl:message terminate="yes">Every &lt;fixup&gt; needs a &lt;dll&gt; element with the fixup's file name.</xsl:message>
                    </xsl:if>
                    <xsl:call-template name="checkElements">
                        <xsl:with-param name="parent" select="."/>
                        <xsl:with-param name="allowed"> dll config </xsl:with-param>
                    </xsl:call-template>
                    <xsl:call-template name="checkValues">
                        <xsl:with-param name="values" select="dll"/>
                    </xsl:call-template>
                    <xsl:for-each select="(dll/@*)[1]">
                        <xsl:call-template name="attributeError"/>
                    </xsl:for-each>
                    <!--
                        Name the fixup the way PSF matches dll names (find_config in PsfRuntime\Config.cpp): ignore case,
                        then remove .dll and a trailing 32 or 64, so FileRedirectionFixup64.dll is FileRedirectionFixup.
                    -->
                    <xsl:variable name="dllLower" select="translate(normalize-space(dll), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz')" />
                    <xsl:variable name="dllBase" select="substring($dllLower, 1, string-length($dllLower) - 4 * (substring($dllLower, string-length($dllLower) - 3) = '.dll'))" />
                    <xsl:variable name="bitness" select="substring($dllBase, string-length($dllBase) - 1)" />
                    <xsl:variable name="fixupName" select="substring($dllBase, 1, string-length($dllBase) - 2 * ($bitness = '32' or $bitness = '64'))" />
                    "dll": "<xsl:value-of select="normalize-space(dll)"/>"
                    <!--
                        Each fixup's config is converted by its own branch, which first checks that the config has
                        only the elements it converts. Anything else stops the conversion, rather than being left
                        out of config.json without a warning.
                    -->
                    <xsl:choose>
                    <xsl:when test="$fixupName = 'waitfordebuggerfixup'">
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config"/>
                            <xsl:with-param name="allowed"> enabled </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkAttributes"/>
                        <xsl:call-template name="checkValues">
                            <xsl:with-param name="values" select="config/enabled"/>
                        </xsl:call-template>
                        <xsl:if test="normalize-space(config/enabled) != ''">
                        , "config" :
                        {
                            <xsl:call-template name="boolProperty">
                                <xsl:with-param name="name">enabled</xsl:with-param>
                                <xsl:with-param name="node" select="config/enabled"/>
                                <xsl:with-param name="comma" select="false()"/>
                            </xsl:call-template>
                        }
                        </xsl:if>
                    </xsl:when>
                    <xsl:when test="$fixupName = 'tracefixup'">
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config"/>
                            <xsl:with-param name="allowed"> traceMethod traceLevels breakOn waitForDebugger traceFunctionEntry traceCallingModule ignoreDllLoad </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config/traceLevels"/>
                            <xsl:with-param name="allowed"> traceLevel* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config/breakOn"/>
                            <xsl:with-param name="allowed"> break* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkAttributes">
                            <xsl:with-param name="allowed"> traceLevels/traceLevel@level breakOn/break@level </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkValues">
                            <xsl:with-param name="values" select="config/*[not(self::traceLevels or self::breakOn)] | config/traceLevels/traceLevel | config/breakOn/break"/>
                        </xsl:call-template>
                        <xsl:for-each select="config/traceLevels/traceLevel | config/breakOn/break">
                            <xsl:variable name="level" select="normalize-space(@level)"/>
                            <xsl:if test="$level = ''">
                                <xsl:message terminate="yes"><xsl:value-of select="normalize-space(ancestor::fixup/dll)"/>: every &lt;<xsl:value-of select="name()"/>&gt; needs a level attribute, for example level="default".</xsl:message>
                            </xsl:if>
                            <!-- PSF refuses a config.json in which an object has the same key twice. -->
                            <xsl:if test="preceding-sibling::*[normalize-space(@level) = $level]">
                                <xsl:message terminate="yes"><xsl:value-of select="normalize-space(ancestor::fixup/dll)"/>: &lt;<xsl:value-of select="name(..)"/>&gt; has more than one &lt;<xsl:value-of select="name()"/>&gt; with level="<xsl:value-of select="$level"/>".</xsl:message>
                            </xsl:if>
                        </xsl:for-each>
                        <!-- Every property is written with a leading comma, and the comma before the first one is removed. -->
                        <xsl:variable name="traceProperties">
                            <xsl:if test="config/traceMethod">
                                , "traceMethod": "<xsl:value-of select="config/traceMethod"/>"
                            </xsl:if>
                            <xsl:if test="config/traceLevels">
                                , "traceLevels":
                                {
                                    <xsl:for-each select="config/traceLevels/traceLevel">
                                        "<xsl:value-of select="normalize-space(@level)"/>": "<xsl:value-of select="current()"/>"
                                        <xsl:if test="position()!=last()">
                                            ,
                                        </xsl:if>
                                    </xsl:for-each>
                                }
                            </xsl:if>
                            <xsl:if test="config/breakOn">
                                , "breakOn":
                                {
                                    <xsl:for-each select="config/breakOn/break">
                                        "<xsl:value-of select="normalize-space(@level)"/>": "<xsl:value-of select="current()"/>"
                                        <xsl:if test="position()!=last()">
                                            ,
                                        </xsl:if>
                                    </xsl:for-each>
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
                        </xsl:variable>
                        ,"config":
                        {
                            <xsl:value-of select="substring-after($traceProperties, ',')"/>
                        }
                    </xsl:when>
                    <xsl:when test="$fixupName = 'fileredirectionfixup'">
                        <xsl:variable name="redirectedPaths" select="config/redirectedPaths" />
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config"/>
                            <xsl:with-param name="allowed"> redirectedPaths </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="$redirectedPaths"/>
                            <xsl:with-param name="allowed"> packageRelative* packageDriveRelative* knownFolders* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="$redirectedPaths/packageRelative | $redirectedPaths/packageDriveRelative"/>
                            <xsl:with-param name="allowed"> pathConfig* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="$redirectedPaths/knownFolders"/>
                            <xsl:with-param name="allowed"> knownFolder* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="$redirectedPaths/knownFolders/knownFolder"/>
                            <xsl:with-param name="allowed"> id relativePaths </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="$redirectedPaths/knownFolders/knownFolder/relativePaths"/>
                            <xsl:with-param name="allowed"> relativePath* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:variable name="pathConfigs" select="$redirectedPaths/*/pathConfig | $redirectedPaths/knownFolders/knownFolder/relativePaths/relativePath"/>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="$pathConfigs"/>
                            <xsl:with-param name="allowed"> base patterns redirectTargetBase redirectedTargetBase isExclusion IsExclusion isReadOnly IsReadOnly </xsl:with-param>
                        </xsl:call-template>
                        <xsl:for-each select="$pathConfigs[(redirectTargetBase and redirectedTargetBase) or (isExclusion and IsExclusion) or (isReadOnly and IsReadOnly)][1]">
                            <xsl:message terminate="yes"><xsl:value-of select="normalize-space(ancestor::fixup/dll)"/>: a &lt;<xsl:value-of select="name()"/>&gt; has the same setting under two spellings (such as isReadOnly and IsReadOnly), and only one of them would be converted.</xsl:message>
                        </xsl:for-each>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="$pathConfigs/patterns"/>
                            <xsl:with-param name="allowed"> pattern* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkAttributes"/>
                        <xsl:call-template name="checkValues">
                            <xsl:with-param name="values" select="$pathConfigs/*[not(self::patterns)] | $pathConfigs/patterns/pattern | $redirectedPaths/knownFolders/knownFolder/id"/>
                        </xsl:call-template>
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
                    </xsl:when>
                    <xsl:when test="$fixupName = 'reglegacyfixups'">
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config"/>
                            <xsl:with-param name="allowed"> remediations* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config/remediations"/>
                            <xsl:with-param name="allowed"> remediation* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config/remediations/remediation"/>
                            <xsl:with-param name="allowed"> type hive patterns access key values dependency data* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config/remediations/remediation/patterns"/>
                            <xsl:with-param name="allowed"> pattern* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config/remediations/remediation/values"/>
                            <xsl:with-param name="allowed"> value* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config/remediations/remediation/data"/>
                            <xsl:with-param name="allowed"> key values </xsl:with-param>
                        </xsl:call-template>
                        <!-- The children of data/values are registry value names, so any element name is allowed there. -->
                        <xsl:for-each select="(config/remediations/remediation/data/values/text()[normalize-space() != ''])[1]">
                            <xsl:message terminate="yes"><xsl:value-of select="normalize-space(ancestor::fixup/dll)"/>: Format.xsl doesn't convert the text '<xsl:value-of select="normalize-space()"/>' directly in &lt;values&gt;. Write each registry value as an element, for example &lt;value name="Path"&gt;data&lt;/value&gt;.</xsl:message>
                        </xsl:for-each>
                        <xsl:call-template name="checkAttributes">
                            <xsl:with-param name="allowed"> data/values/value@name </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkValues">
                            <xsl:with-param name="values" select="config/remediations/remediation/*[not(self::patterns or self::values or self::data)]
                                                                  | config/remediations/remediation/patterns/pattern
                                                                  | config/remediations/remediation/values/value
                                                                  | config/remediations/remediation/data/key
                                                                  | config/remediations/remediation/data/values/*"/>
                        </xsl:call-template>
                        <!-- Each child of data/values becomes a key named after the registry value, and PSF refuses a
                             config.json in which an object has the same key twice. -->
                        <xsl:for-each select="config/remediations/remediation/data/values/*">
                            <xsl:variable name="valueName">
                                <xsl:call-template name="registryValueName"/>
                            </xsl:variable>
                            <!-- Registry value names are case-insensitive, so Path and path are the same value. -->
                            <xsl:variable name="upper" select="'ABCDEFGHIJKLMNOPQRSTUVWXYZ'"/>
                            <xsl:variable name="lower" select="'abcdefghijklmnopqrstuvwxyz'"/>
                            <xsl:for-each select="preceding-sibling::*">
                                <xsl:variable name="otherName">
                                    <xsl:call-template name="registryValueName"/>
                                </xsl:variable>
                                <xsl:if test="translate($otherName, $upper, $lower) = translate($valueName, $upper, $lower)">
                                    <xsl:message terminate="yes"><xsl:value-of select="normalize-space(ancestor::fixup/dll)"/>: a &lt;data&gt; has the registry value '<xsl:value-of select="$valueName"/>' more than once.</xsl:message>
                                </xsl:if>
                            </xsl:for-each>
                        </xsl:for-each>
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
                                                    <xsl:for-each select="values/*">
                                                        "<xsl:call-template name="registryValueName"/>": "<xsl:value-of select="current()"/>"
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
                    </xsl:when>
                    <xsl:when test="$fixupName = 'dynamiclibraryfixup'">
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config"/>
                            <xsl:with-param name="allowed"> forcePackageDllUse relativeDllPaths </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config/relativeDllPaths"/>
                            <xsl:with-param name="allowed"> relativeDllPath* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config/relativeDllPaths/relativeDllPath"/>
                            <xsl:with-param name="allowed"> name filepath </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkAttributes"/>
                        <xsl:call-template name="checkValues">
                            <xsl:with-param name="values" select="config/forcePackageDllUse | config/relativeDllPaths/relativeDllPath/*"/>
                        </xsl:call-template>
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
                    </xsl:when>
                    <xsl:when test="$fixupName = 'envvarfixup'">
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config"/>
                            <xsl:with-param name="allowed"> envVars </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config/envVars"/>
                            <xsl:with-param name="allowed"> envVar* </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkElements">
                            <xsl:with-param name="parent" select="config/envVars/envVar"/>
                            <xsl:with-param name="allowed"> name value useregistry dependency </xsl:with-param>
                        </xsl:call-template>
                        <xsl:call-template name="checkAttributes"/>
                        <xsl:call-template name="checkValues">
                            <xsl:with-param name="values" select="config/envVars/envVar/*"/>
                        </xsl:call-template>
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
                    </xsl:when>
                    <xsl:when test="config/* or config/@* or normalize-space(config) != ''">
                        <xsl:message terminate="yes"><xsl:value-of select="dll"/>: Format.xsl doesn't know this fixup, so it can't convert its config. Write config.json by hand, or add a branch for the fixup to Format.xsl.</xsl:message>
                    </xsl:when>
                    </xsl:choose>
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

    <!--
        Called from a fixup. Stops the conversion if an element in $parent has an attribute, text of its own, or a child
        element that would be left out of config.json: one not named in $allowed, or a second one with the same name.
        $allowed lists names separated by spaces, with a space before the first and after the last; a name followed
        by * may repeat.
    -->
    <xsl:template name="checkElements">
        <xsl:param name="parent"/>
        <xsl:param name="allowed"/>
        <!-- Messages start with the dll name when called from a fixup. -->
        <xsl:variable name="prefix" select="concat(normalize-space(dll), substring(': ', 1, 2 * (normalize-space(dll) != '')))"/>
        <xsl:for-each select="$parent/*">
            <xsl:variable name="name" select="name()"/>
            <xsl:choose>
                <xsl:when test="contains($allowed, concat(' ', $name, '* '))"/>
                <xsl:when test="contains($allowed, concat(' ', $name, ' '))">
                    <xsl:if test="preceding-sibling::*[name() = $name]">
                        <xsl:message terminate="yes"><xsl:value-of select="$prefix"/>&lt;<xsl:value-of select="name(..)"/>&gt; has more than one &lt;<xsl:value-of select="$name"/>&gt;, and only the first would be converted.</xsl:message>
                    </xsl:if>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:message terminate="yes"><xsl:value-of select="$prefix"/>Format.xsl doesn't convert &lt;<xsl:value-of select="$name"/>&gt; in &lt;<xsl:value-of select="name(..)"/>&gt;, so it would be left out of config.json. Check its spelling; element names are case-sensitive. Expected one of:<xsl:value-of select="translate($allowed, '*', '')"/></xsl:message>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:for-each>
        <xsl:for-each select="($parent/text()[normalize-space() != ''])[1]">
            <xsl:message terminate="yes"><xsl:value-of select="$prefix"/>Format.xsl doesn't convert the text '<xsl:value-of select="normalize-space()"/>' directly in &lt;<xsl:value-of select="name(..)"/>&gt;, so it would be left out of config.json. Expected child elements:<xsl:value-of select="translate($allowed, '*', '')"/></xsl:message>
        </xsl:for-each>
        <xsl:for-each select="($parent/@*)[1]">
            <xsl:call-template name="attributeError"/>
        </xsl:for-each>
    </xsl:template>

    <!--
        Called from a fixup. Stops the conversion if any element in its config has an attribute, except those in
        $allowed, written as parent/element@attribute or grandparent/parent/element@attribute.
    -->
    <xsl:template name="checkAttributes">
        <xsl:param name="allowed"/>
        <xsl:for-each select="(config//@*[not(contains($allowed, concat(' ', name(../..), '/', name(..), '@', name(), ' '))
                                              or contains($allowed, concat(' ', name(../../..), '/', name(../..), '/', name(..), '@', name(), ' ')))])[1]">
            <xsl:call-template name="attributeError"/>
        </xsl:for-each>
    </xsl:template>

    <xsl:template name="attributeError">
        <xsl:message terminate="yes"><xsl:value-of select="normalize-space(ancestor::fixup/dll)"/>: Format.xsl doesn't convert the attribute <xsl:value-of select="name()"/>="<xsl:value-of select="."/>" on &lt;<xsl:value-of select="name(..)"/>&gt;, so it would be left out of config.json.</xsl:message>
    </xsl:template>

    <!--
        Called from a fixup. Stops the conversion if an element in $values, whose text is written as a value, has
        child elements: their text would be merged into one value.
    -->
    <xsl:template name="checkValues">
        <xsl:param name="values"/>
        <xsl:for-each select="($values/*)[1]">
            <xsl:message terminate="yes"><xsl:value-of select="normalize-space(ancestor::fixup/dll)"/>: &lt;<xsl:value-of select="name(..)"/>&gt; holds a value, so the &lt;<xsl:value-of select="name()"/>&gt; inside it would be merged into that value's text.</xsl:message>
        </xsl:for-each>
    </xsl:template>

    <!-- The registry value name of a RegLegacyFixups data/values child: the name attribute of <value name="...">, or the element name. -->
    <xsl:template name="registryValueName">
        <xsl:choose>
            <xsl:when test="self::value and @name"><xsl:value-of select="@name"/></xsl:when>
            <xsl:otherwise><xsl:value-of select="local-name()"/></xsl:otherwise>
        </xsl:choose>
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
