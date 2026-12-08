-- WX26-P1-034 ナナシ　其ノ参ノ天
-- 【自】《自分ターン》《ターン１回》：あなたの＜微菌＞のシグニ１体が場に出たとき、対戦相手のシグニゾーン１つに【ウィルス】１つを置く。このターン、あなたの効果によって対戦相手の感染状態のシグニのパワーが－（マイナス）される場合、代わりに２倍－（マイナス）される。
-- 【起】《ゲーム１回》ブラインド《黒×0》：次の対戦相手のアタックフェイズの間、あなたのシグニは【シャドウ】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return Duel.GetTurnPlayer()==tp and eg:Filter(function(x) return x:GetControler()==tp and aux.ClassFilter(0,RACE_BIKIN)(x) end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local zs={}
    for _,z in ipairs(Duel.GetSigniZones(1-tp)) do
      if not Duel.HasVirus(z) then table.insert(zs,z) end
    end
    if #zs>0 then
      local z=Duel.SelectZone(tp,zs)
      if z then Duel.PlaceVirus(z) end
    end
    -- [の間] このターン、あなたの効果によって対戦相手の感染状態のシグニのパワーが－される場合、代わりに２倍－される
    local dm=Effect.CreateEffect(e:GetHandler())
    dm:SetType(EFFECT_TYPE_FIELD)
    dm:SetCode(EFFECT_DOUBLE_MINUS)
    dm:SetTargetRange(0,LOCATION_SZONE)
    dm:SetTarget(function(e2,x) return x:IsSigni() and x:IsInfected() end)
    dm:SetLabel(1)
    dm:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(dm,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    -- [の間] 次の対戦相手のアタックフェイズの間、あなたのシグニは【シャドウ】を得る
    local sh=Effect.CreateEffect(e:GetHandler())
    sh:SetType(EFFECT_TYPE_FIELD)
    sh:SetCode(EFFECT_SHADOW)
    sh:SetTargetRange(LOCATION_SZONE,0)
    sh:SetCondition(function(e2) return Duel.GetTurnPlayer()==1-tp and Duel.GetPhase()==PHASE_ATTACK end)
    sh:SetTarget(function(e2,x) return x:IsSigni() end)
    sh:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(sh,tp)
  end)
  c:RegisterEffect(e2)
end
