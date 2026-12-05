-- WXDi-P12-030 レイラ・ザ・クラック
-- 【出】：ターン終了時まで、このルリグは「【自】《ターン１回》：対戦相手のシグニによってあなたのライフクロス１枚がクラッシュされたとき、対戦相手のライフクロス１枚をクラッシュする。」を得る。
-- 【出】《赤》《無》：ターン終了時まで、このルリグは「【自】《ターン１回》：対戦相手のルリグによってあなたのライフクロス１枚がクラッシュされたとき、対戦相手のライフクロス１枚をクラッシュする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  for i,kind in ipairs{TYPE_SIGNI,TYPE_LRIG} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if i==2 then e1:SetEnaCost("{R}{C}") end
    e1:SetOperation(function(e)
      local h=e:GetHandler()
      -- [まで] ターン終了時まで 이 루리그가 얻는 【自】. 크러시한 카드가 상대의 그 종류(FAQ 1: 시그니의 라이프 버스트는 근사로 세지 않는다)
      local g=Effect.CreateEffect(h)
      g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Ability(id,i-1))
      g:SetCode(EVENT_CRUSHED)
      g:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
      g:SetCountLimit(1)
      g:SetCondition(function(e2,tp,eg,ep)
        local x=Duel.GetCrusher()
        return ep==tp and x~=nil and x:GetControler()~=tp and x:IsType(kind==TYPE_LRIG and TYPE_LRIG+TYPE_ASSIST_LRIG or kind)
      end)
      g:SetOperation(function(e2,tp) Duel.Crush(1-tp,1) end)
      g:SetReset(RESET_PHASE+PHASE_END)
      h:GrantEffect(g)
    end)
    c:RegisterEffect(e1)
  end
end
