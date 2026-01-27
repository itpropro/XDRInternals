function ConvertTo-XdrIdentityUserIdentifiers {
    <#
    .SYNOPSIS
        Converts user data to the userIdentifiers object required for MDI identity APIs.

    .DESCRIPTION
        Converts a resolved user object or individual user parameters into the complex userIdentifiers
        object used by MDI identity APIs. This internal helper function handles the 17-property 
        structure including complexId, armId/armIds, and other identity fields.

        This function is intended for internal use by Get-XdrIdentityUser and
        Get-XdrIdentityUserTimeline cmdlets.

    .PARAMETER AadId
        The Azure AD object ID of the user.

    .PARAMETER Upn
        The User Principal Name of the user.

    .PARAMETER Sid
        The Security Identifier (SID) of the user.

    .PARAMETER RadiusUserId
        The Radius user ID in format "User_{tenantId}_{userId}".

    .PARAMETER AccountName
        The account name (display name) of the user.

    .PARAMETER AccountDomain
        The account domain of the user.

    .PARAMETER ResolvedUser
        A resolved user object from Get-XdrIdentityUser containing full identifiers.

    .PARAMETER TenantId
        The tenant ID to use for constructing radiusUserId if not provided.

    .EXAMPLE
        ConvertTo-XdrIdentityUserIdentifiers -AadId "a2307c5a-76df-4513-b575-0537842c1d8b"
        Returns a userIdentifiers object with the aad property set.

    .EXAMPLE
        ConvertTo-XdrIdentityUserIdentifiers -ResolvedUser $user
        Returns a complete userIdentifiers object from a resolved user.

    .OUTPUTS
        Hashtable
        Returns the userIdentifiers object ready for API consumption.
    #>
    [OutputType([System.Collections.Hashtable])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'Identifiers is a collection of identity properties, plural is intentional')]
    [CmdletBinding(DefaultParameterSetName = 'ByIdentifier')]
    param (
        [Parameter(ParameterSetName = 'ByIdentifier')]
        [string]$AadId,

        [Parameter(ParameterSetName = 'ByIdentifier')]
        [string]$Upn,

        [Parameter(ParameterSetName = 'ByIdentifier')]
        [string]$Sid,

        [Parameter(ParameterSetName = 'ByIdentifier')]
        [string]$RadiusUserId,

        [Parameter(ParameterSetName = 'ByIdentifier')]
        [string]$AccountName,

        [Parameter(ParameterSetName = 'ByIdentifier')]
        [string]$AccountDomain,

        [Parameter(ParameterSetName = 'ByIdentifier')]
        [string]$TenantId,

        [Parameter(Mandatory, ParameterSetName = 'ByResolvedUser', ValueFromPipeline)]
        [PSObject]$ResolvedUser
    )

    process {
        if ($PSCmdlet.ParameterSetName -eq 'ByResolvedUser') {
            # Build from resolved user object - extract the ids property
            $ids = if ($ResolvedUser.ids) { $ResolvedUser.ids } elseif ($ResolvedUser.results.ids) { $ResolvedUser.results.ids } else { $ResolvedUser }

            # Build the full userIdentifiers object from resolved data
            $userIdentifiers = @{
                thirdPartyProviderAccountId = $ids.thirdPartyProviderAccountId
                thirdPartyIdentityProvider  = $ids.thirdPartyIdentityProvider
                complexId                   = if ($ids.complexId) {
                    @{
                        id   = $ids.complexId.id
                        saas = $ids.complexId.saas
                        inst = $ids.complexId.inst
                    }
                } else { $null }
                ad                          = $ids.ad
                aad                         = $ids.aad
                sid                         = $ids.sid
                cloudSid                    = $ids.cloudSid
                accountName                 = $ids.accountName
                accountDomain               = $ids.accountDomain
                sentinelUpn                 = $ids.sentinelUpn
                upn                         = $ids.upn
                armId                       = $ids.armId
                armIds                      = $ids.armIds
                sentinelWorkspaceId         = $ids.sentinelWorkspaceId
                radiusUserId                = $ids.radiusUserId
                tenantId                    = if ($ids.tenantId) { $ids.tenantId } elseif ($ResolvedUser.TenantId) { $ResolvedUser.TenantId } else { $null }
            }
        } else {
            # Build from individual parameters - minimal object
            $userIdentifiers = @{}

            if ($AadId) {
                $userIdentifiers['aad'] = $AadId
                # Build complexId if we have aad
                $userIdentifiers['complexId'] = @{
                    id   = $AadId
                    saas = 11161  # Standard SAAS value for MDI
                    inst = 0
                }
            }

            if ($Upn) {
                $userIdentifiers['upn'] = $Upn
            }

            if ($Sid) {
                $userIdentifiers['sid'] = $Sid
                $userIdentifiers['cloudSid'] = $Sid
            }

            if ($RadiusUserId) {
                $userIdentifiers['radiusUserId'] = $RadiusUserId
            } elseif ($AadId -and $TenantId) {
                # Construct radiusUserId from aadId and tenantId
                # Note: This is a guess at the user portion - the actual userId comes from resolve
                Write-Verbose "RadiusUserId not provided, will need to be resolved from API"
            }

            if ($AccountName) {
                $userIdentifiers['accountName'] = $AccountName
            }

            if ($AccountDomain) {
                $userIdentifiers['accountDomain'] = $AccountDomain
            }

            if ($TenantId) {
                $userIdentifiers['tenantId'] = $TenantId
            }
        }

        return $userIdentifiers
    }
}
