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
            <xsl:if test="inPackageContext">
            , "inPackageContext": <xsl:value-of select="inPackageContext"/>
            </xsl:if>
            <xsl:if test="stopOnScriptError">
            , "stopOnScriptError": <xsl:value-of select="stopOnScriptError"/>
            </xsl:if>
            <xsl:if test="scriptExecutionMode">
            , "scriptExecutionMode": "<xsl:value-of select="scriptExecutionMode"/>"
            </xsl:if>
            <xsl:if test="monitor">
            , "monitor" :
            {
                "executable": "<xsl:value-of select="monitor/executable"/>"
                , "arguments": "<xsl:value-of select="monitor/arguments"/>"
                <xsl:if test="monitor/asadmin">
                    , "asadmin": <xsl:value-of select="monitor/asadmin"/>
                </xsl:if>
                <xsl:if test="monitor/wait">
                    , "wait": <xsl:value-of select="monitor/wait"/>
                </xsl:if>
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
    ],
    "processes" : [
    <xsl:for-each select="processes/process">
        {
            "executable": "<xsl:value-of select="executable"/>"
            <xsl:if test="fixups/fixup">
            ,"fixups": [
                <xsl:for-each select="fixups/fixup">
                {
                    <xsl:variable name="dllName" select="dll" />
                    "dll": "<xsl:value-of select="dll"/>"
                    <xsl:if test="contains($dllName, 'WaitForDebuggerFixup')">
                        , "config" :
                        {
                            "enabled": <xsl:value-of select="config/enabled"/>
                        }
                    </xsl:if>
                    <xsl:if test="contains($dllName, 'TraceFixup')">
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

                            <xsl:if test="config/waitForDebugger">
                            , "waitForDebugger": <xsl:value-of select="config/waitForDebugger"/>
                            </xsl:if>

                            <xsl:if test="config/traceFunctionEntry">
                                , "traceFunctionEntry": <xsl:value-of select="config/traceFunctionEntry"/>
                            </xsl:if>

                            <xsl:if test="config/traceCallingModule">
                                , "traceCallingModule": <xsl:value-of select="config/traceCallingModule"/>
                            </xsl:if>

                            <xsl:if test="config/ignoreDllLoad">
                                ,"ignoreDllLoad": <xsl:value-of select="config/ignoreDllLoad" />
                            </xsl:if>
                        }
                    </xsl:if>
                    <xsl:if test="contains($dllName, 'FileRedirection')">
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
                    <xsl:if test="contains($dllName, 'RegLegacyFixups')">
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
                                                        "<xsl:value-of select="local-name()"/>": "<xsl:value-of select="current()"/>"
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
                    <xsl:if test="contains($dllName, 'DynamicLibraryFixup')">
                        ,"config":
                        {
                            "forcePackageDllUse": <xsl:value-of select="config/forcePackageDllUse"/>
                            <xsl:if test="config/relativeDllPaths">
                                , "relativeDllPaths": [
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
                    <xsl:if test="contains($dllName, 'EnvVarFixup')">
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
}
    </xsl:template>

    <!-- A startScript or endScript object. -->
    <xsl:template name="script">
        <xsl:param name="script"/>
                {
                    "scriptPath": "<xsl:value-of select="$script/scriptPath"/>"
                    , "scriptArguments": "<xsl:value-of select="$script/scriptArguments"/>"
                    <xsl:if test="$script/runInVirtualEnvironment">
                    , "runInVirtualEnvironment": <xsl:value-of select="$script/runInVirtualEnvironment"/>
                    </xsl:if>
                    <xsl:if test="$script/runOnce">
                    , "runOnce": <xsl:value-of select="$script/runOnce"/>
                    </xsl:if>
                    <xsl:if test="$script/showWindow">
                    , "showWindow": <xsl:value-of select="$script/showWindow"/>
                    </xsl:if>
                    <xsl:if test="$script/waitForScriptToFinish">
                    , "waitForScriptToFinish": <xsl:value-of select="$script/waitForScriptToFinish"/>
                    </xsl:if>
                    <xsl:if test="$script/timeout">
                    , "timeout": <xsl:value-of select="$script/timeout"/>
                    </xsl:if>
                }
    </xsl:template>

    <!-- A FileRedirectionFixup base/patterns object: a pathConfig or a knownFolder relativePath. -->
    <xsl:template name="pathConfig">
                                        {
                                            "base": "<xsl:value-of select="base"/>",
                                            "patterns":
                                            <xsl:call-template name="stringArray">
                                                <xsl:with-param name="items" select="patterns/pattern"/>
                                            </xsl:call-template>
                                            <xsl:if test="redirectTargetBase">
                                            , "redirectTargetBase": "<xsl:value-of select="redirectTargetBase"/>"
                                            </xsl:if>
                                            <!-- The FileRedirectionFixup readme spells these with a capital I in its XML example. -->
                                            <xsl:if test="isExclusion|IsExclusion">
                                            , "isExclusion": <xsl:value-of select="isExclusion|IsExclusion"/>
                                            </xsl:if>
                                            <xsl:if test="isReadOnly|IsReadOnly">
                                            , "isReadOnly": <xsl:value-of select="isReadOnly|IsReadOnly"/>
                                            </xsl:if>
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
