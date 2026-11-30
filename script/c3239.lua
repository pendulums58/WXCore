-- WX22-014 共闘の鍵主　ウムル＝フィーラ
-- 【常】：あなたの場に《差し伸べし者　タウィル》がいるかぎり、このルリグのリミットは１増え、このルリグは追加で白と＜タウィル＞を得る。
-- 【自】《ターン１回》：あなたの効果１つによってあなたのトラッシュからカードが４枚以上デッキに移動したとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
-- 【起】《ターン１回》《アタックフェイズアイコン》エクシード１：このルリグのエクシード能力１つをコストを支払わずに使用する。この能力はあなたの場に《差し伸べし者　タウィル》がいる場合にしか使用できない。
local s,id=GetID()
function s.tawil(tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(3231) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end
function s.initial_effect(c)
  -- [の間] 【常】 《差し伸べし者　タウィル》이 있는 동안 리미트 +1, 추가로 백과 ＜タウィル＞
  for _,v in ipairs({{EFFECT_UPDATE_LIMIT,1},{EFFECT_ADD_COLOR,COLOR_WHITE},{EFFECT_ADD_LRIG_TYPE,LRIG_TAWIL}}) do
    local e0=Effect.CreateEffect(c)
    e0:SetType(EFFECT_TYPE_SINGLE)
    e0:SetDescription(aux.Ability(id,0))
    e0:SetCode(v[1])
    e0:SetRange(LOCATION_LRIG)
    e0:SetCondition(function(e) return s.tawil(e:GetHandlerPlayer()) end)
    e0:SetValue(v[2])
    c:RegisterEffect(e0)
  end
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_MOVED_TO_DECK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r) return r&REASON_EFFECT~=0 and eg:Filter(function(x) return x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_TRASH) end,nil):GetCount()>=4 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-8000) end
  end)  -- [まで] ターン終了時まで
  c:RegisterEffect(e1)
  -- 【起】 이 루리그의 エクシード 능력 하나를 코스트 없이(《差し伸べし者　タウィル》이 있을 때만. 효과 쪽 요구는 처리한다, FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetExceedCost(1)
  e2:SetTiming(TIMING_ATTACK)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e) return s.tawil(e:GetHandlerPlayer()) end)
  e2:SetOperation(function(e,tp) Duel.UseExceedFree(tp,e:GetHandler(),99) end)
  c:RegisterEffect(e2)
end
