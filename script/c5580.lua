-- WXDi-P11-009 ミュウ＝ブロッサム
-- 【常】：【チャーム】が付いている対戦相手のシグニのパワーを－3000する。
-- 【起】《ターン１回》《黒×0》：対戦相手のシグニ１体を対象とし、対戦相手のトラッシュからカード１枚をそれの【チャーム】にする。
-- （【チャーム】は裏向きでシグニに付き、１体に１枚までしか付けられない）
-- 【起】《ゲーム１回》《黒×0》：シグニのない対戦相手のシグニゾーン１つを指定する。このターンと次のターンの間、対戦相手は《無》《無》《無》《無》《無》を支払わないかぎり指定されたシグニゾーンにシグニを新たに配置できない。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:GetCharm()~=nil end)
  e1:SetValue(-3000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or tc:GetCharm() then return end
    local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_TRASH,nil)
    if g:GetCount()>0 then Duel.Charm(Duel.SelectCards(tp,g,1,1):GetFirst(),tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local full={}
    for x in Duel.GetMatchingGroup(nil,tp,0,LOCATION_SIGNI,nil):Iter() do full[x:GetZone()]=true end
    local zones={}
    for _,z in ipairs(Duel.GetSigniZones(1-tp)) do if not full[z] then zones[#zones+1]=z end end
    local z=Duel.SelectZone(tp,zones)
    if not z then return end
    -- [の間] 이 턴과 다음 턴. 정면 강제가 있어도 내지 않고 다른 존에 놓을 수 있다(FAQ 2)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_ZONE_LOCK)
    e1:SetTargetRange(0,1)
    e1:SetValue(z)
    e1:SetEnaCost("{C}{C}{C}{C}{C}")
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
